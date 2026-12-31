import 'dart:convert';

import 'package:crypto/crypto.dart';

import '../../domain/s3_access.dart';

/// The headers that sign a request to an S3 API (AWS Signature Version 4), [headers] included: every one is signed.
/// The path of [url] must need no encoding, and it has no query: Postino asks only for its own objects.
Map<String, String> signS3Request(
  S3Access access, {
  required String method,
  required Uri url,
  required DateTime at,
  Map<String, String> headers = const {},
  List<int> body = const [],
}) {
  final time = '${at.toUtc().toIso8601String().split('.').first.replaceAll(RegExp('[-:]'), '')}Z';
  final day = time.substring(0, 8);
  final payload = '${sha256.convert(body)}';
  final own = {
    for (final MapEntry(:key, :value) in headers.entries) key.toLowerCase(): value.trim(),
    'x-amz-content-sha256': payload,
    'x-amz-date': time,
  };
  // The HTTP client writes the host itself.
  final signed = {...own, 'host': url.authority};
  final names = signed.keys.toList()..sort();
  final canonical = [
    method,
    url.path,
    '',
    for (final n in names) '$n:${signed[n]}',
    '',
    names.join(';'),
    payload,
  ].join('\n');

  final scope = '$day/${access.bucket.region}/s3/aws4_request';
  final toSign = ['AWS4-HMAC-SHA256', time, scope, '${sha256.convert(utf8.encode(canonical))}'].join('\n');
  var key = utf8.encode('AWS4${access.secretAccessKey}') as List<int>;
  for (final part in scope.split('/')) {
    key = _hmac(key, part).bytes;
  }
  return {
    ...own,
    'authorization':
        'AWS4-HMAC-SHA256 Credential=${access.accessKeyId}/$scope, '
        'SignedHeaders=${names.join(';')}, Signature=${_hmac(key, toSign)}',
  };
}

Digest _hmac(List<int> key, String text) => Hmac(sha256, key).convert(utf8.encode(text));
