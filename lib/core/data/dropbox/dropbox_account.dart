import 'dart:convert';

import 'package:http/http.dart' as http;

import '../../domain/result.dart';
import '../oauth/oauth_failed.dart';
import '../oauth/oauth_guard.dart';
import 'dropbox_failure.dart';

/// The address of the Dropbox account [accessToken] belongs to: the token answer names it only by an opaque id.
Future<Result<String>> dropboxAccountAddress(http.Client client, String accessToken) => oauthGuard(() async {
  final r = await client
      .post(
        Uri.https('api.dropboxapi.com', '/2/users/get_current_account'),
        headers: {'authorization': 'Bearer $accessToken'},
      )
      .timeout(const Duration(seconds: 30));
  if (r.statusCode != 200) throw OAuthFailed(dropboxFailure(r));
  return Ok((jsonDecode(utf8.decode(r.bodyBytes)) as Map<String, dynamic>)['email'] as String);
});
