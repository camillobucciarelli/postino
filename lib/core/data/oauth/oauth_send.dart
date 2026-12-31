import 'dart:async';

import 'package:http/http.dart' as http;

import 'oauth_auth.dart';

/// Sends what [build] makes with a valid token of [auth], refreshed once more on a 401. Token and request together get
/// at most [within], so a stalled refresh never holds the caller; a request still in flight then is dropped, never left
/// to finish behind a retry.
Future<http.Response> sendAuthorized(
  OAuthAuth auth,
  http.Client client,
  http.Request Function(Future<void> abort) build, {
  required Duration within,
}) async {
  final abort = Completer<void>();
  try {
    return await auth
        .authorized((access) {
          final request = build(abort.future)..headers['authorization'] = 'Bearer $access';
          return client.send(request).then(http.Response.fromStream);
        })
        .timeout(within);
  } on TimeoutException {
    abort.complete();
    rethrow;
  }
}
