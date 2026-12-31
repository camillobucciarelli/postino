import 'dart:async';

import 'package:http/http.dart' as http;

import '../../domain/platform_services.dart';
import '../../domain/result.dart';
import '../../domain/s3_access.dart';
import '../oauth/oauth_failed.dart';
import 's3_failure.dart';
import 's3_signer.dart';

/// The object calls of an S3 API over HTTPS, signed with the keys that [_access] gives at each call: the transport under
/// `S3SettingsBackend` and `S3Probe`.
class S3Http(
  final Future<S3Access?> Function() _access,
  final http.Client _http,
  final Clock _clock, {
  final Duration _timeout = const Duration(seconds: 30),
}) {
  /// [method] on the object [key] of the bucket, both with no character to encode; anything but a 2xx throws an
  /// [OAuthFailed].
  Future<http.Response> send(
    String method,
    String key, {
    Map<String, String> headers = const {},
    List<int> body = const [],
  }) async {
    final access = await _access().timeout(_timeout);
    if (access == null) throw const OAuthFailed(AuthFailure(reason: 'S3: no keys'));
    final endpoint = access.bucket.endpoint;
    if (!endpoint.isScheme('https')) throw const OAuthFailed(UnexpectedFailure('S3: endpoint not HTTPS'));
    final url = endpoint.replace(path: '/${access.bucket.name}/$key');
    final abort = Completer<void>();
    final request = http.AbortableRequest(method, url, abortTrigger: abort.future)
      // The signature is for this address: a redirect means another region, and never gets the keys' signature.
      ..followRedirects = false
      ..headers.addAll(
        signS3Request(
          access,
          method: method,
          url: url,
          at: _clock.now(),
          // Compressed on the way, an object may lose the ETag that a conditional write needs.
          headers: {...headers, 'accept-encoding': 'identity'},
          body: body,
        ),
      )
      ..bodyBytes = body;
    final http.Response r;
    try {
      r = await _http.send(request).then(http.Response.fromStream).timeout(_timeout);
    } on TimeoutException {
      abort.complete();
      rethrow;
    }
    if (r.statusCode >= 200 && r.statusCode < 300) return r;
    throw OAuthFailed(s3Failure(r, _clock.now()));
  }
}
