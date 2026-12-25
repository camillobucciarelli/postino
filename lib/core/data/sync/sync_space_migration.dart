import 'dart:async';
import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:injectable/injectable.dart';

import '../../domain/account.dart';
import '../../domain/platform_services.dart';
import '../../domain/result.dart';
import '../../domain/settings_repository.dart';
import '../../domain/sync_space.dart';
import '../accounts_lock.dart';
import '../device_settings_store.dart';
import '../gmail/google_client.dart';
import '../gmail/google_scopes.dart';
import '../oauth/oauth_auth.dart';
import '../oauth/oauth_failed.dart';
import '../oauth/oauth_tokens.dart';
import '../postino_database.dart';
import '../row_mappers.dart';

/// Moves the sync of a Postino before ADR 0026, which ran on a Gmail Account, to a Spazio di sincronizzazione on the
/// same Drive file, with a copy of the Account's token and no new sign-in. It must end before `SettingsSync` and
/// `AccountsSettingsMirror` start: a removal already arrived would delete the token to copy.
///
/// The token is copied only if it opens Drive. Otherwise (no token, no permission, an Account da ricollegare) the space
/// is born without one, and its first cycle asks to connect it again.
@lazySingleton
class SyncSpaceMigration(
  final PostinoDatabase _db,
  final SettingsRepository _settings,
  final SecureStore _keychain,
  final AccountsLock _lock,
  final http.Client _http,
  final Clock _clock,
  final Connectivity _connectivity, {
  @ignoreParam final GoogleClient _client = const GoogleClient.fromEnvironment(),
  @ignoreParam final Duration _retryAfter = const Duration(seconds: 30),
}) {
  Timer? _timer;
  Completer<void>? _waiting;
  var _stopped = false;

  /// [retry] asked while a try was in flight: if that one fails, the next does not wait.
  var _again = false;

  /// One try: true when the move is done, or there is none to do. For a background task, which never waits.
  Future<bool> attempt() async {
    try {
      await _move();
      return true;
    } on Object catch (e) {
      // The type only: the error may name the Account.
      debugPrint('[settings] space migration: ${e.runtimeType}');
      return false;
    }
  }

  /// The space still to move, until then invisible to the rest of Postino.
  Future<SyncSpace?> pending() async {
    final id = await _db.deviceSettingsDao.read(legacySyncAccountKey);
    return id == null ? null : _spaceOf(id);
  }

  /// Tries until the move is done, or there is none to do; a locked keychain, or no answer about the permissions of
  /// an old token, is tried again after [_retryAfter], doubling up to 32 times it, or as soon as the network is back or
  /// [retry] asks. False when [stop] came first.
  Future<bool> run() async {
    _stopped = false;
    final network = _connectivity.onChanged.listen((online) {
      if (online) retry();
    });
    try {
      for (var failures = 0; !_stopped; failures++) {
        _again = false;
        if (await attempt() || _stopped) break;
        if (_again) continue;
        final waiting = _waiting = Completer<void>();
        _timer = Timer(_retryAfter * (1 << min(failures, 5)), retry);
        await waiting.future;
      }
    } finally {
      unawaited(network.cancel());
    }
    return !_stopped;
  }

  /// Ends the wait of [run]: back in foreground, or the user has just chosen a space.
  void retry() {
    _again = true;
    _timer?.cancel();
    if (_waiting case final w? when !w.isCompleted) w.complete();
  }

  /// Gives up the retry waiting; what was not moved is at the next start.
  void stop() {
    _stopped = true;
    retry();
  }

  Future<void> _move() async {
    final id = await _db.deviceSettingsDao.read(legacySyncAccountKey);
    if (id == null) return;
    final account = await _accountOf(id);
    final tokens = account?.status == AccountStatus.attivo ? await _driveTokens(id) : null;
    final space = await _spaceOf(id);
    await _lock.run(() async {
      // The user connected a space, or chose Nessuno, meanwhile: that stands.
      if (await _db.deviceSettingsDao.read(legacySyncAccountKey) != id) return;
      // The token first: cut short in between, the next start does it all again.
      await tokens?.write(_keychain, space.id);
      await _settings.setSyncSpace(space);
    });
  }

  Future<Account?> _accountOf(String id) async {
    final row = (await _db.accountsDao.byPosition()).where((r) => r.id == id).firstOrNull;
    return row == null ? null : accountOf(row);
  }

  /// An Account no longer here (a removal cut short) still names its space: the id is `gmail:address`.
  Future<SyncSpace> _spaceOf(String id) async =>
      SyncSpace.of(SyncService.drive, (await _accountOf(id))?.address ?? id.substring(id.indexOf(':') + 1));

  /// The tokens of the Account [id] if they open Drive, else null. Tokens saved before their scopes were kept (#321)
  /// learn them from a refresh.
  Future<OAuthTokens?> _driveTokens(String id) async {
    final auth = OAuthAuth(id, _keychain, _http, _clock, client: _client);
    var tokens = await auth.tokens();
    if (tokens != null && tokens.scopes.isEmpty) {
      try {
        tokens = await auth.refresh(tokens);
      } on OAuthFailed catch (e) {
        // Only a refused token is no token; a trouble of Google's, or of the network, is tried again.
        if (e.failure is! AuthFailure) rethrow;
        return null;
      }
    }
    return tokens != null && tokens.scopes.contains(driveScope) ? tokens : null;
  }
}
