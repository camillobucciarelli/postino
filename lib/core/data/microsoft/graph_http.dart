import 'dart:async';
import 'dart:collection';
import 'dart:convert';
import 'dart:math' show min;

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

import '../../domain/platform_services.dart';
import '../../domain/result.dart';
import '../json_objects.dart';
import '../oauth/oauth_auth.dart';
import '../oauth/oauth_failed.dart';
import 'graph_failure.dart';
import 'microsoft_auth.dart';
import 'microsoft_client.dart';

/// Microsoft Graph over HTTP for one Account (`/v1.0/me/...`): tokens from [microsoftAuth], refreshed when expired
/// and once more on a 401; a throttled request waits its `Retry-After` and is tried once more; at most
/// [maxConcurrent] requests at a time, Outlook's limit per mailbox. Failures are thrown as [OAuthFailed].
class GraphHttp(
  String accountId,
  SecureStore keychain,
  final http.Client _http,
  final Clock _clock, {
  MicrosoftClient client = const MicrosoftClient.fromEnvironment(),
  final Future<void> Function(Duration) _sleep = Future<void>.delayed,

  /// The longest wait for an answer to start, and between two of its chunks.
  final Duration _timeout = const Duration(seconds: 30),

  /// What a 403 means to calls that need a permission of their own; null: an unexpected error.
  final Failure? _forbidden,
}) {
  this : _auth = microsoftAuth(accountId, keychain, _http, _clock, client: client);

  static const host = 'graph.microsoft.com';
  static final _api = Uri.https(host, '/v1.0/me/');

  /// Outlook serves at most 4 concurrent requests per mailbox.
  static const maxConcurrent = 4;

  /// Immutable ids: a message keeps its id when it moves to another folder. Pages of 100 items.
  static const prefer = 'IdType="ImmutableId", odata.maxpagesize=100';

  /// The wait of a throttled request without `Retry-After`, and the longest one honoured.
  static const _defaultWait = Duration(seconds: 5);
  static const _maxWait = Duration(seconds: 60);

  final OAuthAuth _auth;
  var _running = 0;
  final _waiting = Queue<Completer<void>>();

  /// Refreshes the access token now; a revoked refresh token is [AuthFailure].
  Future<void> refreshAuth() async {
    await _auth.refresh(await _auth.tokens());
  }

  /// GET [path] (under `/v1.0/me/`) with [query]; [prefer] adds preferences to [GraphHttp.prefer]. [first]: it goes ahead
  /// of the requests waiting for a slot.
  Future<Map<String, dynamic>> get(
    String path, {
    Map<String, String> query = const {},
    String? prefer,
    bool first = false,
  }) => _request(
    'GET',
    _api.resolve(path).replace(queryParameters: query.isEmpty ? null : query),
    prefer: prefer,
    first: first,
  );

  /// GET of the raw bytes at [path] (an attachment's `$value`), read as they arrive: [onProgress] gets the share
  /// read out of `Content-Length`, and completing [cancel] aborts the request (`http.RequestAbortedException`).
  Future<Uint8List> getBytes(String path, {void Function(double done)? onProgress, Future<void>? cancel}) async =>
      (await _response('GET', _api.resolve(path), onProgress: onProgress, cancel: cancel)).bodyBytes;

  /// GET of a `@odata.nextLink` or `@odata.deltaLink`. Only Graph's own links: the token goes to no other host,
  /// and a link that is not one (a tampered cursor) is [NotFoundFailure].
  Future<Map<String, dynamic>> follow(String link, {bool first = false}) {
    final url = Uri.tryParse(link);
    if (url == null || url.scheme != 'https' || url.host != host) throw const OAuthFailed(NotFoundFailure());
    return _request('GET', url, first: first);
  }

  /// A write: [method] on [path], [body] as JSON or [text] as `text/plain` (a message as base64 MIME), [headers]
  /// added to the request (`If-Match`). Without [retryThrottled] a throttled one is a [RateLimitFailure] at once: what the
  /// write was decided on may be old once the wait is over, and the caller looks again after [waitOut].
  Future<Map<String, dynamic>> send(
    String method,
    String path, {
    Object? body,
    String? text,
    Map<String, String> headers = const {},
    bool retryThrottled = true,
    bool first = false,
  }) => _request(
    method,
    _api.resolve(path),
    body: body,
    text: text,
    headers: headers,
    retryThrottled: retryThrottled,
    first: first,
  );

  /// Every item of the collection [path], following `@odata.nextLink`.
  Future<List<Map<String, dynamic>>> list(String path, {Map<String, String> query = const {}}) async {
    final items = <Map<String, dynamic>>[];
    for (var page = await get(path, query: query); ; page = await follow(page['@odata.nextLink'] as String)) {
      items.addAll(jsonObjects(page['value']));
      if (page['@odata.nextLink'] == null) return items;
    }
  }

  Future<Map<String, dynamic>> _request(
    String method,
    Uri url, {
    Object? body,
    String? text,
    String? prefer,
    Map<String, String> headers = const {},
    bool retryThrottled = true,
    bool first = false,
  }) async {
    final r = await _response(
      method,
      url,
      body: body,
      text: text,
      prefer: prefer,
      headers: headers,
      retryThrottled: retryThrottled,
      first: first,
    );
    // A 204 (a DELETE) has no body.
    return r.body.isEmpty ? const {} : jsonDecode(r.body) as Map<String, dynamic>;
  }

  Future<http.Response> _response(
    String method,
    Uri url, {
    Object? body,
    String? text,
    String? prefer,
    Map<String, String> headers = const {},
    void Function(double done)? onProgress,
    Future<void>? cancel,
    bool retryThrottled = true,
    bool first = false,
  }) async {
    final payload = text ?? (body == null ? null : jsonEncode(body));
    final type = text == null ? 'application/json' : 'text/plain';
    Future<http.Response> send(String token) =>
        _slot(() => _send(method, url, token, payload, type, prefer, headers, onProgress, cancel), first: first);

    var r = await _auth.authorized(send);
    if (retryThrottled && graphThrottled(r)) {
      await _sleep(_retryAfter(r) ?? _defaultWait);
      // Authorized again: the token may have expired during the wait.
      r = await _auth.authorized(send);
    }
    if (r.statusCode >= 200 && r.statusCode < 300) return r;
    // Never the Authorization header nor the query: method, path and status only.
    if (graphThrottled(r)) debugPrint('[graph] throttled: $method ${url.path} ${r.statusCode}');
    throw OAuthFailed(failureOf(r, url.path));
  }

  /// Waits what [limit] asks, before the one new try of the caller.
  Future<void> waitOut(RateLimitFailure limit) => _sleep(limit.retryAfter?.difference(_clock.now()) ?? _defaultWait);

  /// The [Failure] of [r], the answer of [path] (a request of its own or one in a `$batch`) that is not a success.
  Failure failureOf(http.Response r, String path) {
    if (_forbidden case final failure? when r.statusCode == 403) return failure;
    final wait = _retryAfter(r);
    return graphFailure(r, path, retryAfter: wait == null ? null : _clock.now().add(wait));
  }

  /// One try; a timeout aborts the connection too, before its slot goes to the next request.
  Future<http.Response> _send(
    String method,
    Uri url,
    String access,
    String? payload,
    String type,
    String? extraPrefer,
    Map<String, String> headers,
    void Function(double done)? onProgress,
    Future<void>? cancel,
  ) async {
    final abort = Completer<void>();
    final request =
        http.AbortableRequest(
            method,
            url,
            abortTrigger: cancel == null ? abort.future : Future.any([cancel, abort.future]),
          )
          ..headers['authorization'] = 'Bearer $access'
          ..headers['prefer'] = extraPrefer == null ? prefer : '$prefer, $extraPrefer'
          ..headers.addAll(headers);
    if (payload != null) {
      request
        ..headers['content-type'] = type
        ..body = payload;
    }
    try {
      final streamed = await _http.send(request).timeout(_timeout);
      final total = streamed.contentLength ?? 0;
      var read = 0;
      // At most [_timeout] between two chunks: a long download is fine, a stalled one is not.
      final bytes = await http.ByteStream(
        streamed.stream.timeout(_timeout).map((chunk) {
          read += chunk.length;
          // Only an answer that is the file: an error body would restart the progress at the retry.
          if (total > 0 && streamed.statusCode < 300) onProgress?.call(min(1, read / total));
          return chunk;
        }),
      ).toBytes();
      return http.Response.bytes(bytes, streamed.statusCode, headers: streamed.headers, request: streamed.request);
    } on TimeoutException {
      abort.complete();
      rethrow;
    }
  }

  /// Runs [request] once fewer than [maxConcurrent] are running; a finished one hands its slot to the next waiting.
  Future<T> _slot<T>(Future<T> Function() request, {bool first = false}) async {
    if (_running < maxConcurrent) {
      _running++;
    } else {
      final turn = Completer<void>();
      first ? _waiting.addFirst(turn) : _waiting.add(turn);
      await turn.future;
    }
    try {
      return await request();
    } finally {
      if (_waiting.isNotEmpty) {
        _waiting.removeFirst().complete();
      } else {
        _running--;
      }
    }
  }

  /// The `Retry-After` header in seconds, capped at [_maxWait]; null without one.
  static Duration? _retryAfter(http.Response r) {
    final secs = int.tryParse(r.headers['retry-after'] ?? '');
    if (secs == null) return null;
    final wait = Duration(seconds: secs);
    return wait > _maxWait ? _maxWait : wait;
  }
}
