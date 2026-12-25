import 'dart:async';
import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:injectable/injectable.dart';

import '../domain/account.dart';
import '../domain/attachment_repository.dart';
import '../domain/platform_services.dart';
import '../domain/synced_settings.dart';
import 'account_credentials.dart';
import 'account_settings_json.dart';
import 'accounts_lock.dart';
import 'mail_store.dart';
import 'postino_database.dart';
import 'row_mappers.dart';
import 'sync/provider_factory.dart';

/// Keeps the `accounts` table a mirror of the voci `accounts/<accountId>` of the Impostazioni di Postino
/// (ADR 0016), the source of truth for address, Provider, color and position; the status stays local.
/// - a live voce for an Account missing here adds it da ricollegare (the SyncEngine skips it), or attivo when its
///   credentials came first from the file (ADR 0019);
/// - a live voce for an Account here updates address, color and position, keeping its status;
/// - a tombstone removes the Account here, its local mail, its attachment cache and its credentials, never the Spazio di
///   sincronizzazione, which has its own (ADR 0026): one still to upload goes up with the next cycle;
/// - an Account here without a voce is left alone.
/// A pass that fails (a locked keychain) is tried again after [_retryAfter], doubling up to 32 times it.
@lazySingleton
class AccountsSettingsMirror(
  final PostinoDatabase _db,
  final MailStore _store,
  final SecureStore _keychain,
  final AccountsLock _lock,
  final AttachmentRepository _attachments, {
  @ignoreParam final Duration _retryAfter = const Duration(seconds: 30),
}) {
  final _subs = <StreamSubscription<Object?>>[];
  Timer? _retry;
  var _failures = 0;
  Future<void>? _running;
  var _again = false;

  /// Aligns the Accounts now, then at each change of their voci.
  void start() {
    if (_subs.isNotEmpty) return;
    _subs.add(_db.postinoSettingsDao.watchPrefixWithTombstones(accountsSettingPrefix).listen((_) => _kick()));
  }

  /// Stops the triggers and the retry, and waits for the pass in flight.
  Future<void> stop() async {
    _retry?.cancel();
    _retry = null;
    final subs = [..._subs];
    _subs.clear();
    await Future.wait([for (final s in subs) s.cancel()]);
    await _running;
  }

  /// A pass now; while one runs, one more after it. Never two at once.
  void _kick() {
    if (_running != null) {
      _again = true;
      return;
    }
    _running = _run();
  }

  Future<void> _run() async {
    try {
      do {
        _again = false;
        _retry?.cancel();
        try {
          await reconcile();
          _failures = 0;
        } on Object catch (e) {
          debugPrint('[accounts] mirror: $e');
          // ponytail: retried while the app runs, at most every 32 × _retryAfter; nothing persists across a restart,
          // where the first pass tries again anyway.
          if (_subs.isNotEmpty) _retry = Timer(_retryAfter * (1 << min(_failures++, 5)), _kick);
        }
      } while (_again);
    } finally {
      _running = null;
    }
  }

  /// One pass, in a transaction that reads the voci again: a connection writing the Account and its voce together
  /// is seen whole or not at all, so its Account is never taken for a removed one.
  /// Under the AccountsLock, taken before the transaction as connectGmail does: a reconnection in flight is never
  /// left without the credentials it just wrote.
  @visibleForTesting
  Future<void> reconcile() => _lock.run(() async {
    final removed = await _db.transaction(() async {
      final removed = <String>[];
      final here = {for (final r in await _db.accountsDao.byPosition()) r.id: accountOf(r)};
      for (final row in await _db.postinoSettingsDao.readPrefixWithTombstones(accountsSettingPrefix)) {
        final id = row.key.substring(accountsSettingPrefix.length);
        final local = here[id];
        if (row.deleted) {
          // Removed here already, or never here.
          if (local == null) continue;
          // Credentials first: a crash in between leaves an Account da ricollegare, never a token without its Account.
          // ponytail: a token refresh in flight may write the credentials again after this; the window is narrow and
          // the token never leaves the device. A per-Account lock with the refresh if it ever matters.
          await deleteCredentials(_keychain, _db, id);
          await _store.deleteAccountRows(id);
          removed.add(id);
          continue;
        }
        final synced = decodeAccountSettings(id, row.value);
        if (synced == null) continue;
        if (local == null) {
          // The same address through another Provider is another Account (ADR 0016): it is added too.
          await _db.accountsDao.upsert(
            await hasCredentials(_keychain, id)
                ? Account(
                    id: id,
                    address: synced.address,
                    provider: synced.provider,
                    color: synced.color,
                    position: synced.position,
                  )
                : synced,
          );
        } else if (!sameAccountSettings(local, synced)) {
          await _db.accountsDao.updateSettings(synced);
        }
      }
      return removed;
    });
    if (removed.isEmpty) return;
    // After the commit, as for a removal here (#174): the adapters (an IMAP session) close, the search index and
    // the attachment cache let go of the removed mail. A cache that cannot be emptied fails nothing.
    for (final id in removed) {
      unawaited(forgetProvider(id));
    }
    await _store.optimizeSearch();
    try {
      await _attachments.clear();
    } on Object catch (e) {
      debugPrint('[accounts] mirror: attachment cache not cleared, ${e.runtimeType}');
    }
  });
}
