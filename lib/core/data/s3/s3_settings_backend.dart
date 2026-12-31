import 'dart:convert';

import '../../domain/result.dart';
import '../../domain/settings_backend.dart';
import '../oauth/oauth_failed.dart';
import '../oauth/oauth_guard.dart';
import 's3_http.dart';

/// The file of the Impostazioni di Postino in a bucket (ADR 0026), over [S3Http]. It moves sealed text and never sees
/// the key (ADR 0019). A write names the ETag it read, and the service refuses it when the file changed since:
/// `SettingsExchange` then reads, merges and writes again.
class S3SettingsBackend(final S3Http _s3) implements SettingsBackend {
  /// The file in the bucket.
  static const key = 'postino-settings.json';

  /// The ETag the last read or write found; null when there was no file, or nothing was read yet: a write then only
  /// creates it.
  String? _etag;

  /// No Postino ever wrote it in clear here.
  @override
  bool get mayBePlain => false;

  @override
  Future<Result<List<String>>> read() => oauthGuard(() async {
    try {
      final r = await _s3.send('GET', key);
      _etag = r.headers['etag'] ?? (throw const FormatException('S3: no ETag'));
      // Anyone with the keys can overwrite this file: bytes that are no text are a damaged file, not a failed read.
      return Ok([utf8.decode(r.bodyBytes, allowMalformed: true)]);
    } on OAuthFailed catch (e) {
      if (e.failure is! NotFoundFailure) rethrow;
      _etag = null;
      return const Ok([]);
    }
  });

  @override
  Future<Result<void>> write(String text) => oauthGuard(() async {
    final etag = _etag;
    try {
      final r = await _s3.send(
        'PUT',
        key,
        headers: {'content-type': 'application/json', if (etag == null) 'if-none-match': '*' else 'if-match': etag},
        body: utf8.encode(text),
      );
      _etag = r.headers['etag'] ?? (throw const FormatException('S3: no ETag'));
      return const Ok(null);
    } on OAuthFailed catch (e) {
      // Deleted since it was read: for some services a file that is not there, not a condition that failed.
      if (e.failure is NotFoundFailure) return const Err(SettingsConflictFailure());
      rethrow;
    }
  });

  /// One key, one object: two devices that create it at once conflict instead of doubling it.
  @override
  Future<Result<void>> dropDuplicates() async => const Ok(null);
}
