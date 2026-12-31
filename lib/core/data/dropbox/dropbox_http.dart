import 'dart:convert';
import 'dart:typed_data';

import 'package:http/http.dart' as http;

import '../../domain/platform_services.dart';
import '../oauth/oauth_auth.dart';
import '../oauth/oauth_failed.dart';
import '../oauth/oauth_send.dart';
import 'dropbox_client.dart';
import 'dropbox_failure.dart';

/// The file calls of Dropbox over HTTP for one Spazio di sincronizzazione (ADR 0026), with the token kept under its id:
/// the transport under `DropboxSettingsBackend`, as `DriveHttp` is under Drive's.
class DropboxHttp(
  String spaceId,
  SecureStore keychain,
  final http.Client _http,
  Clock clock, {
  DropboxClient client = const DropboxClient.fromEnvironment(),
  final Duration _timeout = const Duration(seconds: 30),
}) {
  this : _auth = OAuthAuth(spaceId, keychain, _http, clock, client: client);

  final OAuthAuth _auth;

  /// `files/[call]` with [arg] (ASCII only: it travels in a header) and the [content] it uploads; anything but a 200
  /// throws a [OAuthFailed].
  Future<http.Response> files(String call, Map<String, Object?> arg, {Uint8List? content}) async {
    final url = Uri.https('content.dropboxapi.com', '/2/files/$call');
    final r = await sendAuthorized(_auth, _http, (abort) {
      final request = http.AbortableRequest('POST', url, abortTrigger: abort);
      request.headers['dropbox-api-arg'] = jsonEncode(arg);
      if (content != null) {
        // As bytes: a body given as text would add a charset, which Dropbox does not expect.
        request
          ..headers['content-type'] = 'application/octet-stream'
          ..bodyBytes = content;
      }
      return request;
    }, within: _timeout);
    if (r.statusCode == 200) return r;
    // Only a new consent gives a token that works: the next call reads it from the keychain (#395).
    if (r.statusCode == 401) _auth.forget();
    throw OAuthFailed(dropboxFailure(r));
  }
}
