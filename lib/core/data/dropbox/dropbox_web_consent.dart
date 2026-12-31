import 'package:http/http.dart' as http;
import 'package:injectable/injectable.dart';

import '../../domain/dropbox_consent.dart';
import '../../domain/error_log.dart';
import '../../domain/oauth_grant.dart';
import '../../domain/platform_services.dart';
import '../../domain/result.dart';
import '../oauth/oauth_authorize.dart';
import '../oauth/oauth_browser.dart';
import '../oauth/oauth_exchange.dart';
import 'dropbox_account.dart';
import 'dropbox_client.dart';

/// Dropbox consent in the system browser (authorization code + PKCE, no App secret), then code exchange.
@Singleton(as: DropboxConsent, env: [Environment.prod])
class DropboxWebConsent(
  final http.Client _http,
  final Clock _clock,
  final ErrorLog _log, {
  @ignoreParam final DropboxClient _client = const DropboxClient.fromEnvironment(),
  @ignoreParam final Authenticate _authenticate = systemBrowser,
  @ignoreParam bool? loopback,
}) implements DropboxConsent {
  this : _loopback = loopback ?? loopbackRedirectPlatform;

  final bool _loopback;

  /// The file, and the address to name the space by. Dropbox grants all of them or none.
  static const _scopes = 'account_info.read files.content.read files.content.write';

  @override
  bool get available => _client.id.isNotEmpty;

  @override
  Future<Result<OAuthGrant>> run({bool anotherAccount = false}) async {
    if (!available) return const Err(ConfigurationFailure('DROPBOX_APP_KEY'));
    final redirect = _loopback ? loopbackRedirect : '${_client.scheme}://2/token';
    final authorized = await authorizeInBrowser(
      authenticate: _authenticate,
      endpoint: DropboxClient.authorizeEndpoint,
      query: {
        'client_id': _client.id,
        'scope': _scopes,
        'token_access_type': 'offline',
        // Without it Dropbox may answer at once for the account signed in, with nothing on screen to say which.
        'force_reapprove': 'true',
        if (anotherAccount) 'force_reauthentication': 'true',
      },
      redirect: redirect,
      callbackScheme: _loopback ? redirect : _client.scheme,
    );
    if (authorized case Err(:final failure)) return Err(failure);
    final exchanged = await exchangeCode(_http, _client, (authorized as Ok<AuthorizationCode>).value, _log);
    if (exchanged case Err(:final failure)) return Err(failure);
    final tokens = (exchanged as Ok<TokenResponse>).value;
    return switch (await dropboxAccountAddress(_http, tokens.accessToken)) {
      Err(:final failure) => Err(failure),
      Ok(value: final address) => tokens.grant(address: address, clock: _clock),
    };
  }
}
