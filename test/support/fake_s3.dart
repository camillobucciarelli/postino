import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:postino/core/data/s3/s3_signer.dart';
import 'package:postino/core/domain/s3_access.dart';
import 'package:postino/core/domain/s3_bucket.dart';

/// The keys and the bucket that [FakeS3] knows.
final s3Access = S3Access(
  bucket: S3Bucket(endpoint: Uri.parse('https://acme.r2.cloudflarestorage.com'), name: 'postino'),
  accessKeyId: 'id-of-ada',
  secretAccessKey: 'signs-for-ada',
);

/// An object storage in memory, as R2's documentation says it answers: an ETag per write, conditions judged against
/// the object there is, and a refusal for a signature that is not that of [s3Access]. Share one between devices.
class FakeS3() {
  /// The objects by key.
  final objects = <String, String>{};
  final _etags = <String, int>{};
  var _writes = 0;

  final requests = <http.Request>[];

  /// Whether it judges the conditions of a write; some services ignore them.
  bool conditional = true;

  /// The rate limits it still answers to a write.
  int limited = 0;

  /// Runs once before the next write is judged: another device writing in between.
  Future<void> Function()? beforeWrite;

  /// Answers in place of the storage where it gives something.
  http.Response? Function(http.Request)? answer;

  /// While set, every answer waits for it.
  Future<void>? gate;

  late final http.Client client = MockClient(handle);

  static const _file = 'postino-settings.json';
  String? get file => objects[_file];

  /// Writes the file of the Impostazioni from outside; null deletes it.
  void put(String? text) => _set(_file, text);

  void _set(String key, String? text) {
    _etags[key] = ++_writes;
    text == null ? objects.remove(key) : objects[key] = text;
  }

  String _etag(String key) => '"${_etags[key]!.toRadixString(16).padLeft(32, '0')}"';

  static http.Response refusal(
    int status,
    String? code, {
    String message = '',
    Map<String, String> headers = const {},
  }) => http.Response(
    code == null ? '' : '<?xml version="1.0"?><Error><Code>$code</Code><Message>$message</Message></Error>',
    status,
    headers: headers,
  );

  Future<http.Response> handle(http.Request r) async {
    requests.add(r);
    await gate;
    if (answer?.call(r) case final a?) return a;
    if (!_signed(r)) return refusal(403, 'SignatureDoesNotMatch');
    final [bucket, key] = r.url.pathSegments;
    if (bucket != s3Access.bucket.name) return refusal(404, 'NoSuchBucket');
    switch (r.method) {
      case 'GET':
        final text = objects[key];
        if (text == null) return refusal(404, 'NoSuchKey');
        return http.Response.bytes(utf8.encode(text), 200, headers: {'etag': _etag(key)});
      case 'DELETE':
        objects.remove(key);
        return http.Response('', 204);
      case 'PUT':
        final before = beforeWrite;
        beforeWrite = null;
        await before?.call();
        if (limited > 0) {
          limited--;
          return refusal(429, 'TooManyRequests');
        }
        final there = objects.containsKey(key);
        final holds = switch ((r.headers['if-none-match'], r.headers['if-match'])) {
          ('*', null) => !there,
          (null, final etag?) => there && etag == _etag(key),
          _ => throw StateError('a write without a condition'),
        };
        if (conditional && !holds) return refusal(412, 'PreconditionFailed');
        _set(key, utf8.decode(r.bodyBytes));
        return http.Response('', 200, headers: {'etag': _etag(key)});
    }
    throw StateError(r.method);
  }

  static bool _signed(http.Request r) {
    final d = r.headers['x-amz-date']!;
    final at = DateTime.parse('${d.substring(0, 8)}T${d.substring(9)}');
    const own = {'authorization', 'x-amz-date', 'x-amz-content-sha256', 'content-length'};
    final expected = signS3Request(
      s3Access,
      method: r.method,
      url: r.url,
      at: at,
      headers: {
        for (final MapEntry(:key, :value) in r.headers.entries)
          if (!own.contains(key)) key: value,
      },
      body: r.bodyBytes,
    );
    return expected['authorization'] == r.headers['authorization'];
  }
}
