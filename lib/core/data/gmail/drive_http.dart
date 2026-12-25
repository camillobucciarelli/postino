import 'dart:async';

import 'package:http/http.dart' as http;

import '../../domain/platform_services.dart';
import '../../domain/result.dart';
import '../oauth/oauth_auth.dart';
import '../oauth/oauth_failed.dart';
import 'google_client.dart';
import 'google_failure.dart';

/// Drive v3 over HTTP for one Spazio di sincronizzazione (ADR 0026), with the token kept under its id: the transport
/// under `DriveSettingsBackend`, as `GmailHttp` is under `GmailProvider`. A token refused is an [AuthFailure], one
/// without the scope a [DriveScopeFailure]: both ask to connect the space again, and no Account is touched.
class DriveHttp(
  String spaceId,
  SecureStore keychain,
  final http.Client _http,
  Clock clock, {
  GoogleClient client = const GoogleClient.fromEnvironment(),
  final Duration _timeout = const Duration(seconds: 30),
}) {
  this : _auth = OAuthAuth(spaceId, keychain, _http, clock, client: client);

  final OAuthAuth _auth;

  /// A Drive call with a valid token, refreshed once more on a 401. Token and request together get at most
  /// [_timeout], so a stalled refresh never holds the caller; anything but a 200 or 204 throws a [OAuthFailed].
  Future<http.Response> send(String method, Uri url, {String? body, String? type}) async {
    final abort = Completer<void>();
    final http.Response r;
    try {
      r = await _auth
          .authorized((access) {
            final request = http.AbortableRequest(method, url, abortTrigger: abort.future)
              ..headers['authorization'] = 'Bearer $access';
            if (body != null) {
              request
                ..headers['content-type'] = type!
                ..body = body;
            }
            return _http.send(request).then(http.Response.fromStream);
          })
          .timeout(_timeout);
    } on TimeoutException {
      // A request still in flight is dropped, never left to finish behind a retry.
      abort.complete();
      rethrow;
    }
    if (r.statusCode == 200 || r.statusCode == 204) return r;
    // Only a new consent gives a token that works: the next call reads it from the keychain (#395).
    if (googleScopeMissing(r) || r.statusCode == 401) _auth.forget();
    throw OAuthFailed(switch (r.statusCode) {
      _ when googleRateLimited(r) => const RateLimitFailure(),
      // The token lacks drive.appdata: only a new consent fixes it.
      _ when googleScopeMissing(r) => const DriveScopeFailure(),
      // Still refused with a token just refreshed.
      401 => const AuthFailure(reason: 'Drive: HTTP 401'),
      404 => const NotFoundFailure(),
      // With Google's reason, so the Drive API off (`accessNotConfigured`) reads apart from the rest (#317).
      _ => UnexpectedFailure(['Drive: HTTP ${r.statusCode}', ?googleReason(r)].join(' ')),
    });
  }
}
