import 'package:flutter/foundation.dart';
import 'package:injectable/injectable.dart';

import '../../domain/account.dart';
import '../../domain/google_consent.dart';
import '../../domain/oauth_grant.dart';
import '../../domain/platform_services.dart';
import '../../domain/result.dart';
import '../../domain/settings_repository.dart';
import '../../domain/sync_space.dart';
import '../../domain/sync_space_repository.dart';
import '../accounts_lock.dart';
import '../gmail/google_scopes.dart';
import '../oauth/oauth_tokens.dart';
import 'sync_space_migration.dart';

/// The Spazio di sincronizzazione of this device: its token in the keychain, only there, and the reference to it in the
/// Impostazioni del dispositivo. The token is always written before the reference and deleted before it goes.
@LazySingleton(as: SyncSpaceRepository)
class SyncSpaceService(
  final GoogleConsent _consent,
  final SecureStore _keychain,
  final SettingsRepository _settings,
  final AccountsLock _lock,
  final SyncSpaceMigration _migration,
) implements SyncSpaceRepository {
  /// The keychain answers within this, or the question of «Rimuovi» goes without the permission (#251).
  static const _keychainWithin = Duration(seconds: 3);

  @override
  Future<Result<SyncSpace>> connectDrive({required ConfirmSpaceChange confirmChange}) async {
    final consented = await _consent.drive();
    if (consented case Err(:final failure)) return Err(failure);
    final grant = (consented as Ok<OAuthGrant>).value;
    final space = SyncSpace.of(SyncService.drive, grant.address);
    // The one of an older Postino still to move is in use too: leaving it asks the same.
    final current = await _settings.syncSpace() ?? await _migration.pending();
    if (current != null && current != space && !await confirmChange(current, space)) {
      return const Err(CancelledFailure());
    }
    // Under the lock of the migration, so neither overwrites the token the other has just written.
    return _lock.run(() async {
      final left = await _settings.syncSpace();
      try {
        await OAuthTokens.of(grant).write(_keychain, space.id);
      } on Object catch (e) {
        return Err(UnexpectedFailure('keychain: ${e.runtimeType}'));
      }
      await _settings.setSyncSpace(space);
      // Nothing left to move: the sync waiting for it starts.
      _migration.retry();
      if (left != null && left != space) {
        // ponytail: a keychain that refuses here keeps the old token, unused; the change stands all the same.
        try {
          await OAuthTokens.delete(_keychain, left.id);
        } on Object catch (e) {
          debugPrint('[settings] token of the space left not deleted, ${e.runtimeType}');
        }
      }
      return Ok(space);
    });
  }

  @override
  Future<Result<void>> disconnect() => _lock.run(() async {
    if (await _settings.syncSpace() case final space?) {
      try {
        await OAuthTokens.delete(_keychain, space.id);
      } on Object catch (e) {
        return Err(UnexpectedFailure('keychain: ${e.runtimeType}'));
      }
    }
    await _settings.setSyncSpace(null);
    _migration.retry();
    return const Ok(null);
  });

  @override
  Future<bool> keepsMailPermissionOf(Account account) async {
    final space = await _settings.syncSpace();
    final own = SyncSpace.of(SyncService.drive, account.address);
    if (account.provider != ProviderKind.gmail || space != own) return false;
    try {
      return (await OAuthTokens.read(_keychain, own.id).timeout(_keychainWithin))?.scopes.contains(gmailScope) ?? false;
    } on Object {
      // A keychain that cannot be read says nothing about the permission.
      return false;
    }
  }
}
