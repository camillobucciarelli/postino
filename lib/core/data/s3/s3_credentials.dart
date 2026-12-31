import 'dart:convert';

import '../../domain/platform_services.dart';
import '../../domain/s3_access.dart';
import '../../domain/s3_bucket.dart';
import '../sync/space_credentials.dart';

/// The keys of a bucket in the keychain (ADR 0026), with what it takes to use them: never in the synced file, the
/// database or the logs.
class const S3Credentials(final S3Access access) implements SpaceCredentials {
  static String _keychainKey(String spaceId) => 'bucket:$spaceId';

  static Future<S3Credentials?> read(SecureStore keychain, String spaceId) async {
    final raw = await keychain.read(_keychainKey(spaceId));
    if (raw == null) return null;
    final j = jsonDecode(raw) as Map<String, dynamic>;
    return S3Credentials(
      S3Access(
        bucket: S3Bucket(
          endpoint: Uri.parse(j['endpoint'] as String),
          name: j['bucket'] as String,
          region: j['region'] as String,
        ),
        accessKeyId: j['id'] as String,
        secretAccessKey: j['secret'] as String,
      ),
    );
  }

  static Future<void> delete(SecureStore keychain, String spaceId) => keychain.delete(_keychainKey(spaceId));

  @override
  Future<void> write(SecureStore keychain, String ownerId) => keychain.write(
    _keychainKey(ownerId),
    jsonEncode({
      'endpoint': '${access.bucket.endpoint}',
      'bucket': access.bucket.name,
      'region': access.bucket.region,
      'id': access.accessKeyId,
      'secret': access.secretAccessKey,
    }),
  );

  /// Never the keys: they must not end up in logs.
  @override
  String toString() => 'S3Credentials';
}
