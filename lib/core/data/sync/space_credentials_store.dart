import '../../domain/platform_services.dart';
import '../../domain/sync_space.dart';
import '../oauth/oauth_tokens.dart';
import '../s3/s3_credentials.dart';
import 'space_credentials.dart';

/// The credentials of [space] in [keychain]; null when there are none.
Future<SpaceCredentials?> readSpaceCredentials(SecureStore keychain, SyncSpace space) => switch (space.service) {
  SyncService.drive || SyncService.dropbox => OAuthTokens.read(keychain, space.id),
  SyncService.s3 => S3Credentials.read(keychain, space.id),
};

/// Forgets the credentials of [space]: it was left, or never became the active one.
Future<void> deleteSpaceCredentials(SecureStore keychain, SyncSpace space) => switch (space.service) {
  SyncService.drive || SyncService.dropbox => OAuthTokens.delete(keychain, space.id),
  SyncService.s3 => S3Credentials.delete(keychain, space.id),
};
