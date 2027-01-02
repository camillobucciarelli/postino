import 'dart:async';
import 'dart:convert';
import 'dart:io' show IOException;
import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

import '../../domain/platform_services.dart';
import '../../domain/result.dart';
import '../../domain/send_limit.dart';
import '../oauth/oauth_auth.dart';
import '../oauth/oauth_failed.dart';
import '../oauth/oauth_tokens.dart';
import 'google_client.dart';
import 'google_failure.dart';

/// The Gmail API over HTTP for one Account: tokens from the keychain, refreshed when expired or on a 401,
/// quota hits retried with backoff; a read is tried again after a server error or a dropped connection. Failures are thrown as [OAuthFailed], which `oauthGuard` turns into an [Err].
class GmailHttp(
  final String _accountId,
  final SecureStore _keychain,
  final http.Client _http,
  final Clock _clock, {
  required final GoogleClient _client,
  required final Future<void> Function(Duration) _sleep,
  required final Duration _stall,

  // What a token without the scope of the call means: for the mail, the Account is Da ricollegare.
  final Failure _scopeMissing = const AuthFailure(reason: 'gmail API, HTTP 403, scope missing'),
}) {
  static final _api = Uri.parse('https://gmail.googleapis.com/gmail/v1/users/me/');

  /// Retries per request on a quota hit: 1, 2, 4, 8, 16 s (plus jitter), or the server's Retry-After.
  static const _retries = 5;
  static const _maxWait = 32;

  /// Retries of a read on a server error, with the same waits: Google asks to retry a 5xx with backoff.
  static const _serverRetries = 3;
  static const _serverErrors = {500, 502, 503, 504};

  /// The wait before the one new try of a read whose connection dropped (a socket gone stale while the device slept).
  static const _reconnect = Duration(seconds: 1);
  static final _random = Random();

  late final _auth = OAuthAuth(_accountId, _keychain, _http, _clock, client: _client);

  /// Refreshes the access token now.
  Future<void> refreshAuth() async {
    await _auth.refresh(await _auth.tokens());
  }

  /// Tokens with an access token still valid for at least a minute.
  Future<OAuthTokens> validTokens() => _auth.validTokens();

  /// A read: GET [path] with [query]. Without [retryServerErrors] a 5xx is not tried again here: the caller has its
  /// own retry (the cursor's, for the messages of a sync), and a Gmail outage must not multiply the waits.
  /// [onProgress] gets the share of the response read, out of its length or else [expected] bytes;
  /// completing [cancel] aborts it.
  Future<Map<String, dynamic>> get(
    String path, {
    Map<String, Object> query = const {},
    int expected = 0,
    void Function(double done)? onProgress,
    Future<void>? cancel,
    bool retryServerErrors = true,
  }) => _request(
    'GET',
    path,
    query: query,
    expected: expected,
    onProgress: onProgress,
    cancel: cancel,
    retryServerErrors: retryServerErrors,
  );

  /// A write: [method] on [path], [body] as JSON. Without [retryQuota] a quota hit is a [RateLimitFailure] at once: what
  /// the write was decided on may be old once the wait is over, and the caller looks again after [backoff].
  Future<Map<String, dynamic>> send(String method, String path, {Object? body, bool retryQuota = true}) =>
      _request(method, path, body: body, retryQuota: retryQuota);

  /// The wait before the [n]-th new try (from 0) of a request over the quota.
  Future<void> backoff(int n) => _sleep(_backoff(n));

  static Duration _backoff(int n) =>
      Duration(milliseconds: (min(1 << n, _maxWait) * 1000 * (1 + _random.nextDouble() / 4)).round());

  /// A call to the Gmail API: refreshes an expired token first and once more on a 401 ([OAuthAuth.authorized]);
  /// retries a quota hit with backoff.
  Future<Map<String, dynamic>> _request(
    String method,
    String path, {
    Map<String, Object> query = const {},
    Object? body,
    int expected = 0,
    void Function(double done)? onProgress,
    Future<void>? cancel,
    bool retryServerErrors = false,
    bool retryQuota = true,
  }) async {
    final url = _api.resolve(path).replace(queryParameters: query.isEmpty ? null : query);
    final payload = body == null ? null : jsonEncode(body);
    // The token of the last try, refreshed or not, for the retries below.
    late String access;
    Future<http.Response> send(String token) =>
        _attempt(method, url, access = token, payload, cancel, expected, onProgress);

    final request = '$method ${gmailRequestKind(path)}';
    http.Response r;
    // Only a read is sent again on its own: a write that got no answer may have gone through.
    final read = method == 'GET';
    try {
      try {
        r = await _auth.authorized(send);
      } on http.RequestAbortedException {
        rethrow;
      } on Exception catch (e) {
        if (!read || (e is! http.ClientException && e is! IOException)) rethrow;
        await _sleep(_reconnect);
        r = await _auth.authorized(send);
      }
      // Per request, so a quota hit never aborts the page; after the last retry it is a RateLimitFailure.
      // One count for both: a server error is retried only among the first [_serverRetries] tries.
      for (var n = 0; n < _retries; n++) {
        final serverError = retryServerErrors && n < _serverRetries && _serverErrors.contains(r.statusCode);
        if (!(retryQuota && googleRateLimited(r)) && !serverError) break;
        final after = int.tryParse(r.headers['retry-after'] ?? '');
        final wait = after != null ? Duration(seconds: min(after, _maxWait)) : _backoff(n);
        await _sleep(wait);
        r = await send(access);
      }
    } on TimeoutException catch (e) {
      // Which request stalled, and where (#252): the error log has nothing else to tell a stall from no network.
      throw OAuthFailed(OfflineFailure(detail: '$request: ${e.message}', stalled: true));
    } on http.RequestAbortedException {
      rethrow;
    } on http.ClientException catch (e) {
      // The type only: the message of a ClientException may carry the URL, query included.
      throw OAuthFailed(OfflineFailure(detail: '$request: ${e.runtimeType}'));
    } on IOException catch (e) {
      // A TLS handshake cut short, or a connection reset in the middle of the answer: package:http wraps neither.
      throw OAuthFailed(OfflineFailure(detail: '$request: ${e.runtimeType}'));
    }
    if (r.statusCode == 200) return jsonDecode(r.body) as Map<String, dynamic>;
    // batchModify and batchDelete answer with an empty body.
    if (r.statusCode == 204) return const {};
    if (googleRateLimited(r)) {
      // Never the Authorization header or the query: only method, path, status and the start of the body.
      debugPrint(
        '[gmail] rate limited: $request ${r.statusCode} '
        '${r.body.length > 300 ? r.body.substring(0, 300) : r.body}',
      );
    }
    // A new consent may save a token with the scope: the next call reads it (#395).
    if (googleScopeMissing(r)) _auth.forget();
    throw OAuthFailed(switch (r.statusCode) {
      401 => const AuthFailure(reason: 'gmail API, HTTP 401'),
      // Only a new consent fixes it.
      403 when googleScopeMissing(r) => _scopeMissing,
      // An expired history cursor, or a message that no longer exists.
      404 => const NotFoundFailure(),
      // A message over the 35 MB cap of messages.send.
      413 => const SizeLimitFailure(gmailSendLimitBytes),
      400 when RegExp('too large|size limit', caseSensitive: false).hasMatch(r.body) => const SizeLimitFailure(
        gmailSendLimitBytes,
      ),
      400 => RejectedFailure('Gmail $request: ${_errorMessage(r.body)}'),
      _ when googleRateLimited(r) => RateLimitFailure(retryAfter: _retryAfter(r)),
      _ => UnexpectedFailure('Gmail $request: HTTP ${r.statusCode}'),
    });
  }

  /// One try: sends the request, then reads the answer. A timeout in either step aborts the connection too,
  /// so a replay can never overlap a request still uploading.
  Future<http.Response> _attempt(
    String method,
    Uri url,
    String access,
    String? payload,
    Future<void>? cancel,
    int expected,
    void Function(double done)? onProgress,
  ) async {
    final abort = Completer<void>();
    http.StreamedResponse? r;
    try {
      r = await _dispatch(
        method,
        url,
        access,
        payload,
        cancel == null ? abort.future : Future.any([cancel, abort.future]),
      );
      return await _readBody(r, expected, onProgress);
    } on TimeoutException {
      abort.complete();
      // Where it stalled: before the answer began, or in the middle of its body.
      throw TimeoutException(r == null ? 'no answer' : 'answer stalled at HTTP ${r.statusCode}');
    }
  }

  /// Sends the request; the answer must start within [sendTimeout] (a big upload needs time).
  Future<http.StreamedResponse> _dispatch(
    String method,
    Uri url,
    String access,
    String? payload,
    Future<void> abortTrigger,
  ) {
    final request = http.AbortableRequest(method, url, abortTrigger: abortTrigger);
    request.headers['authorization'] = 'Bearer $access';
    if (payload != null) {
      request
        ..headers['content-type'] = 'application/json'
        ..body = payload;
    }
    return _http.send(request).timeout(sendTimeout(request.contentLength, _stall));
  }

  /// Reads the answer, at most [_stall] between two chunks: a long download is fine, a stalled one is not.
  /// [onProgress] gets the share read, out of the response length or else [expected] bytes.
  Future<http.Response> _readBody(http.StreamedResponse r, int expected, void Function(double done)? onProgress) async {
    final total = r.contentLength ?? expected;
    var read = 0;
    final bytes = await http.ByteStream(
      r.stream.timeout(_stall).map((chunk) {
        read += chunk.length;
        if (total > 0) onProgress?.call(min(1, read / total));
        return chunk;
      }),
    ).toBytes();
    return http.Response.bytes(bytes, r.statusCode, headers: r.headers, request: r.request);
  }

  /// The `error.message` of a Google error body, else "HTTP 400".
  static String _errorMessage(String body) {
    try {
      final error = (jsonDecode(body) as Map<String, dynamic>)['error'] as Map<String, dynamic>;
      final m = error['message'];
      if (m is String && m.isNotEmpty) return m;
    } on Object catch (_) {}
    return 'HTTP 400';
  }

  /// The end of a temporary block: "Retry after" plus an ISO timestamp in the body, else the Retry-After header in seconds.
  DateTime? _retryAfter(http.Response r) {
    final at = RegExp(r'Retry after (\S+?Z)').firstMatch(r.body)?.group(1);
    if (at != null) return DateTime.tryParse(at);
    final secs = int.tryParse(r.headers['retry-after'] ?? '');
    return secs == null ? null : _clock.now().add(Duration(seconds: secs));
  }
}

/// Time for the answer to start: [stall] plus 1 s per 50 KB of [bodyBytes] (a 400 kbit/s floor, so 35 MB gets ~12 min).
@visibleForTesting
Duration sendTimeout(int bodyBytes, [Duration stall = const Duration(seconds: 30)]) =>
    stall + Duration(milliseconds: bodyBytes ~/ 50);

/// The words of the Gmail API paths this app calls; any other segment is an id (a message's, a draft's, a label's).
const _pathWords = {
  'messages',
  'history',
  'labels',
  'profile',
  'attachments',
  'drafts',
  'threads',
  'send',
  'modify',
  'trash',
  'batchModify',
  'batchDelete',
  'settings',
  'filters',
};

/// [path] with its ids as `*` (`messages/<id>/attachments/<id>` is `messages/*/attachments/*`): which request it is,
/// for the error log, never which message.
@visibleForTesting
String gmailRequestKind(String path) => [for (final s in path.split('/')) _pathWords.contains(s) ? s : '*'].join('/');
