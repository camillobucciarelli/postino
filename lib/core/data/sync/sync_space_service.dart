import 'dart:async';

import 'package:injectable/injectable.dart';

import '../../domain/account.dart';
import '../../domain/oauth_grant.dart';
import '../../domain/platform_services.dart';
import '../../domain/result.dart';
import '../../domain/s3_access.dart';
import '../../domain/s3_bucket.dart';
import '../../domain/settings_repository.dart';
import '../../domain/space_consent.dart';
import '../../domain/sync_space.dart';
import '../../domain/sync_space_repository.dart';
import '../accounts_lock.dart';
import '../gmail/google_scopes.dart';
import '../oauth/oauth_tokens.dart';
import '../s3/s3_credentials.dart';
import '../s3/s3_probe.dart';
import 'space_credentials.dart';
import 'space_credentials_store.dart';
import 'sync_space_activation.dart';
import 'sync_space_migration.dart';

/// The Spazio di sincronizzazione of this device: its token or its keys in the keychain, only there, and the reference to it in the
/// Impostazioni del dispositivo. They are always written before the reference and deleted before it goes.
@LazySingleton(as: SyncSpaceRepository)
class SyncSpaceService(
  final SpaceConsent _consent,
  final SecureStore _keychain,
  final SettingsRepository _settings,
  final AccountsLock _lock,
  final SyncSpaceMigration _migration,
  final SyncSpaceActivation _activation,
  final S3Probe _probe,
) implements SyncSpaceRepository {
  /// The keychain answers within this, or the question of «Rimuovi» goes without the permission (#251).
  static const _keychainWithin = Duration(seconds: 3);

  @override
  List<SyncService> get services => _consent.services;

  @override
  Future<Result<SyncSpace>> connect(
    SyncService service, {
    required ConfirmSpaceChange confirmChange,
    bool anotherAccount = false,
  }) async {
    final consented = await _consent.run(service, anotherAccount: anotherAccount);
    if (consented case Err(:final failure)) return Err(failure);
    final grant = (consented as Ok<OAuthGrant>).value;
    return _adopt(SyncSpace.of(service, grant.address), OAuthTokens.of(grant), confirmChange);
  }

  @override
  Future<Result<SyncSpace>> connectBucket(
    S3Access access, {
    required ConfirmSpaceChange confirmChange,
    Future<void>? cancel,
  }) async {
    var cancelled = false;
    unawaited(cancel?.then((_) => cancelled = true));
    if (await _probe.check(access) case Err(:final failure)) return Err(failure);
    if (cancelled) return const Err(CancelledFailure());
    return _adopt(access.bucket.space, S3Credentials(access), confirmChange, cancelled: () => cancelled);
  }

  @override
  Future<S3Bucket?> bucket() async {
    final space = await _settings.syncSpace();
    if (space == null || space.service != SyncService.s3) return null;
    try {
      final saved = await S3Credentials.read(_keychain, space.id).timeout(_keychainWithin);
      if (saved != null) return saved.access.bucket;
    } on Object catch (_) {
      // Only the region is lost with it.
    }
    return S3Bucket.of(space);
  }

  Future<Result<SyncSpace>> _adopt(
    SyncSpace space,
    SpaceCredentials credentials,
    ConfirmSpaceChange confirm, {
    bool Function()? cancelled,
  }) async {
    // The one of an older Postino still to move is in use too: leaving it asks the same.
    final current = await _settings.syncSpace() ?? await _migration.pending();
    if (current != null && current != space && !await confirm(current, space)) {
      return const Err(CancelledFailure());
    }
    return switch (await _activation.activate(space, credentials, cancelled: cancelled)) {
      Err(:final failure) => Err(failure),
      Ok() => Ok(space),
    };
  }

  @override
  Future<Result<void>> disconnect() => _lock.run(() async {
    if (await _settings.syncSpace() case final space?) {
      try {
        await deleteSpaceCredentials(_keychain, space);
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
