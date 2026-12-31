import 'package:flutter/foundation.dart';
import 'package:injectable/injectable.dart';

import '../../domain/platform_services.dart';
import '../../domain/result.dart';
import '../../domain/settings_repository.dart';
import '../../domain/sync_space.dart';
import '../accounts_lock.dart';
import '../postino_database.dart';
import 'space_credentials.dart';
import 'space_credentials_store.dart';
import 'sync_key.dart';
import 'sync_key_store.dart';
import 'sync_space_migration.dart';

/// Makes a Spazio di sincronizzazione the active one: its credentials, the key that opens its file if there is a new one,
/// and only then the reference, so the sync never starts on a space without them.
@lazySingleton
class SyncSpaceActivation(
  final PostinoDatabase _db,
  final SecureStore _keychain,
  final SyncKeyStore _keys,
  final SettingsRepository _settings,
  final AccountsLock _lock,
  final SyncSpaceMigration _migration,
) {
  /// [space] with [credentials]; those of the space left are deleted. With [resume] this device takes the Accounts from
  /// the file: its removals of Accounts give way to any copy there, and the key of [resume], if there is one, takes the
  /// place of the one here. On a failure everything stays as before, and so it does when [cancelled] says that the user
  /// has left by the time another space would take the place of the one here.
  Future<Result<void>> activate(
    SyncSpace space,
    SpaceCredentials credentials, {
    ({SyncKey? key})? resume,
    bool Function()? cancelled,
  }) =>
      // Under the lock of the migration, so neither overwrites the token the other has just written.
      _lock.run(() async {
        final left = await _settings.syncSpace();
        // The lock may have been long to come.
        if (cancelled?.call() ?? false) return const Err(CancelledFailure());
        final key = resume?.key;
        SyncKey? before;
        var keyTouched = false;
        try {
          if (key != null) before = await _keys.read();
          await credentials.write(_keychain, space.id);
          // So may the keychain. On the space in use they are only newer credentials of its own: they stay.
          if (left != space && (cancelled?.call() ?? false)) {
            await _quietly(() => deleteSpaceCredentials(_keychain, space));
            return const Err(CancelledFailure());
          }
          if (key != null) {
            keyTouched = true;
            await _keys.write(key);
          }
          await _db.transaction(() async {
            if (resume != null) await _db.postinoSettingsDao.yieldAccountTombstones();
            await _settings.setSyncSpace(space);
          });
        } on Object catch (e) {
          // The space in use keeps the credentials just written: they are its own, only newer.
          if (left != space) await _quietly(() => deleteSpaceCredentials(_keychain, space));
          if (keyTouched) await _quietly(() => _keys.restore(before));
          return Err(UnexpectedFailure('space not saved: ${e.runtimeType}'));
        }
        // Nothing left to move: the sync waiting for it starts.
        _migration.retry();
        // ponytail: a keychain that refuses here keeps the old token, unused; the change stands all the same.
        if (left != null && left != space) await _quietly(() => deleteSpaceCredentials(_keychain, left));
        return const Ok(null);
      });

  /// A cleanup that never fails what it follows.
  Future<void> _quietly(Future<void> Function() cleanup) async {
    try {
      await cleanup();
    } on Object catch (e) {
      debugPrint('[settings] keychain not cleaned up, ${e.runtimeType}');
    }
  }
}
