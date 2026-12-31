import 'package:http/http.dart' as http;
import 'package:injectable/injectable.dart';

import '../../domain/found_space.dart';
import '../../domain/oauth_grant.dart';
import '../../domain/platform_services.dart';
import '../../domain/result.dart';
import '../../domain/settings_backend.dart';
import '../../domain/space_consent.dart';
import '../../domain/sync_resume_repository.dart';
import '../../domain/sync_space.dart';
import '../../domain/synced_settings.dart';
import '../account_settings_json.dart';
import '../oauth/oauth_tokens.dart';
import '../postino_database.dart';
import 'memory_secure_store.dart';
import 'remote_settings.dart';
import 'settings_backend_factory.dart';
import 'sync_key.dart';
import 'sync_key_store.dart';
import 'sync_space_activation.dart';

/// «Uso già Postino» over the file of a space: it only reads it, with the token in memory until the key opens it.
@LazySingleton(as: SyncResumeRepository)
class SyncResumeService(
  final SpaceConsent _consent,
  final SyncKeyStore _keys,
  final SyncSpaceActivation _activation,
  final PostinoDatabase _db,
  final http.Client _http,
  final Clock _clock, {
  @ignoreParam
  final SettingsBackend Function(SyncSpace, SecureStore, http.Client, Clock) _backendFor = newSettingsBackend,
}) implements SyncResumeRepository {
  @override
  Future<Result<FoundSpace>> connect(SyncService service, {bool anotherAccount = false}) async {
    try {
      final OAuthGrant grant;
      switch (await _consent.run(service, anotherAccount: anotherAccount)) {
        case Err(:final failure):
          return Err(failure);
        case Ok(:final value):
          grant = value;
      }
      final space = SyncSpace.of(service, grant.address);
      final memory = MemorySecureStore();
      await OAuthTokens.of(grant).write(memory, space.id);
      final backend = _backendFor(space, memory, _http, _clock);

      final own = await _keys.read();
      switch (await _read(backend, own)) {
        case Err(:final failure):
          return Err(failure);
        case Ok(value: NoRemoteFile()):
          return Ok(EmptySpace(space));
        case Ok(value: ReadableRemote(opened: true)):
          // Paired before, then disconnected: asking for a code again could lock out who has no other device.
          return Ok(OpenSpace(space, resume: () => _resume(space, memory)));
        case Ok(value: ReadableRemote()):
          // In clear with a key here: an older Postino's, or nothing any Postino wrote there.
          return Err(backend.mayBePlain ? const PlainSettingsFailure() : const IntegrityFailure());
        case Ok(value: UnreadableRemote(:final newer)):
          return Err(newer ? const NewerSettingsFailure() : const IntegrityFailure());
        case Ok(value: LockedRemote()):
          // Regenerated here, the answer of the upload lost: the file may have the key still pending.
          final pending = await _keys.readPending();
          if (pending != null) {
            if (await _read(backend, pending) case Ok(value: ReadableRemote(opened: true))) {
              return Ok(OpenSpace(space, resume: () => _resume(space, memory, key: pending)));
            }
          }
          return Ok(LockedSpace(space, open: (code) => _open(space, backend, memory, code)));
      }
    } on Object catch (e) {
      // The type only: the error may name the account.
      return Err(UnexpectedFailure('resume: ${e.runtimeType}'));
    }
  }

  @override
  Future<bool> hasSyncedAccounts() async => (await _db.postinoSettingsDao.readPrefixWithTombstones(
    accountsSettingPrefix,
  )).any((r) => !r.deleted && decodeAccountSettings(r.key.substring(accountsSettingPrefix.length), r.value) != null);

  Future<Result<OpenSpace>> _open(SyncSpace space, SettingsBackend backend, SecureStore memory, String code) async {
    final key = SyncKey.fromCode(code);
    if (key == null) return const Err(PairingCodeFailure());
    try {
      return switch (await _read(backend, key)) {
        Err(:final failure) => Err(failure),
        Ok(:final value) => switch (pairingFailure(value)) {
          final failure? => Err(failure),
          null => Ok(OpenSpace(space, resume: () => _resume(space, memory, key: key))),
        },
      };
    } on Object catch (e) {
      return Err(UnexpectedFailure('resume: ${e.runtimeType}'));
    }
  }

  Future<Result<RemoteSettings>> _read(SettingsBackend backend, SyncKey? key) async => switch (await backend.read()) {
    Err(:final failure) => Err(failure),
    Ok(value: final copies) => Ok(readRemoteSettings(copies, key, mayBePlain: backend.mayBePlain)),
  };

  /// From [memory], not from the consent: the token may have been refreshed while the user looked for the code.
  Future<Result<void>> _resume(SyncSpace space, SecureStore memory, {SyncKey? key}) async =>
      _activation.activate(space, (await OAuthTokens.read(memory, space.id))!, resume: (key: key));
}
