import 'package:http/http.dart' as http;
import 'package:injectable/injectable.dart';

import '../../domain/error_log.dart';
import '../../domain/microsoft_consent.dart';
import '../../domain/oauth_grant.dart';
import '../../domain/platform_services.dart';
import '../../domain/result.dart';
import '../oauth/oauth_authorize.dart';
import '../oauth/oauth_browser.dart';
import '../oauth/oauth_exchange.dart';
import 'graph_me.dart';
import 'microsoft_client.dart';
import 'microsoft_scopes.dart';

/// Microsoft consent in the system browser (authorization code + PKCE, `common` endpoint: personal, work and school
/// accounts), then code exchange.
@Singleton(as: MicrosoftConsent, env: [Environment.prod])
class MicrosoftWebConsent(
  final http.Client _http,
  final Clock _clock,
  final ErrorLog _log, {
  @ignoreParam final MicrosoftClient _client = const MicrosoftClient.fromEnvironment(),
  @ignoreParam final Authenticate _authenticate = systemBrowser,
  @ignoreParam bool? loopback,
}) implements MicrosoftConsent {
  this : _loopback = loopback ?? loopbackRedirectPlatform;

  final bool _loopback;

  // Polling only for Microsoft in v1: no IMAP.AccessAsUser.All (the IDLE signal), decided with the owner.
  static const _scopes = 'openid email offline_access User.Read Mail.ReadWrite Mail.Send';
  static const _mailScopes = ['Mail.ReadWrite', 'Mail.Send'];

  @override
  Future<Result<OAuthGrant>> run({String? loginHint, bool rules = false}) async {
    if (_client.id.isEmpty) {
      return const Err(ConfigurationFailure('MICROSOFT_CLIENT_ID'));
    }
    // iOS/Android/macOS: the `msal<id>` scheme registered with the app; Windows/Linux: loopback.
    final scheme = _loopback ? loopbackRedirect : 'msal${_client.id}';
    final redirect = _loopback ? scheme : '$scheme://auth';
    final AuthorizationCode code;
    switch (await authorizeInBrowser(
      authenticate: _authenticate,
      endpoint: MicrosoftClient.authorizeEndpoint,
      query: {
        'client_id': _client.id,
        'scope': rules ? '$_scopes $microsoftRulesScope' : _scopes,
        'prompt': 'select_account',
        'login_hint': ?loginHint,
      },
      redirect: redirect,
      callbackScheme: scheme,
    )) {
      case Err(:final failure):
        return Err(failure);
      case Ok(:final value):
        code = value;
    }
    final TokenResponse tokens;
    switch (await exchangeCode(_http, _client, code, _log)) {
      case Err(:final failure):
        return Err(failure);
      case Ok(:final value):
        tokens = value;
    }
    // A closure must not capture [tokens], assigned in a switch: the AOT compiler of Dart 3.14.0 crashes on it
    // (linearscan.cc, `unreachable code`) and no release builds.
    final scopes = tokens.scopes;
    if (!_mailScopes.every((s) => hasMicrosoftScope(scopes, s))) return const Err(MissingPermissionFailure());
    if (rules && !hasMicrosoftScope(scopes, microsoftRulesScope)) return const Err(RulesScopeFailure());
    // Without `email`, `preferred_username` of a work or school account is its UPN, maybe not its mail address:
    // Graph knows the address.
    var address = tokens.claims['email'];
    if (address is! String) {
      switch (await graphMeAddress(_http, tokens.accessToken)) {
        case Err(:final failure):
          return Err(failure);
        case Ok(:final value):
          address = value;
      }
    }
    return tokens.grant(address: address.trim().toLowerCase(), clock: _clock);
  }
}
