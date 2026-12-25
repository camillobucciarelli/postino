import 'package:http/http.dart' as http;
import 'package:injectable/injectable.dart';

import '../../domain/error_log.dart';
import '../../domain/google_consent.dart';
import '../../domain/oauth_grant.dart';
import '../../domain/platform_services.dart';
import '../../domain/result.dart';
import '../oauth/oauth_authorize.dart';
import '../oauth/oauth_browser.dart';
import '../oauth/oauth_exchange.dart';
import 'google_client.dart';
import 'google_scopes.dart';

/// Google consent in the system browser (authorization code + PKCE), then code exchange.
@Singleton(as: GoogleConsent, env: [Environment.prod])
class GoogleWebConsent(
  final http.Client _http,
  final Clock _clock,
  final ErrorLog _log, {
  @ignoreParam final GoogleClient _client = const GoogleClient.fromEnvironment(),
  @ignoreParam final Authenticate _authenticate = systemBrowser,
  @ignoreParam bool? loopback,
}) implements GoogleConsent {
  this : _loopback = loopback ?? loopbackRedirectPlatform;

  final bool _loopback;

  static const _identity = 'openid email';

  @override
  Future<Result<OAuthGrant>> run({String? loginHint, bool drive = false, bool rules = false}) => _consent(
    {
      gmailScope: const MissingPermissionFailure(),
      if (drive) driveScope: const DriveScopeFailure(),
      if (rules) rulesScope: const RulesScopeFailure(),
    },
    prompt: 'consent',
    query: {if (drive || rules) 'include_granted_scopes': 'true', 'login_hint': ?loginHint},
  );

  // Without `include_granted_scopes`, which would bring the mail into the space's token. The account chooser always
  // shows: connecting again is also how the user moves to another account.
  @override
  Future<Result<OAuthGrant>> drive() =>
      _consent(const {driveScope: DriveScopeFailure()}, prompt: 'select_account consent');

  /// The consent for the permissions in [scopes], each with the failure when the user does not grant it.
  Future<Result<OAuthGrant>> _consent(
    Map<String, Failure> scopes, {
    required String prompt,
    Map<String, String> query = const {},
  }) async {
    if (_client.id.isEmpty) {
      return Err(ConfigurationFailure(_loopback ? 'GOOGLE_DESKTOP_CLIENT_ID' : 'GOOGLE_CLIENT_ID'));
    }
    // iOS/Android/macOS: the reversed client ID is the callback scheme Google accepts.
    final scheme = _loopback
        ? loopbackRedirect
        : 'com.googleusercontent.apps.${_client.id.replaceFirst('.apps.googleusercontent.com', '')}';
    final redirect = _loopback ? scheme : '$scheme:/oauth2redirect';
    final AuthorizationCode code;
    switch (await authorizeInBrowser(
      authenticate: _authenticate,
      endpoint: Uri.https('accounts.google.com', '/o/oauth2/v2/auth'),
      query: {
        'client_id': _client.id,
        'scope': [...scopes.keys, _identity].join(' '),
        // Without these Google may skip the refresh_token for an already-authorized client.
        'access_type': 'offline',
        'prompt': prompt,
        ...query,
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
    // Granular consent: the user can untick a permission and still get tokens.
    for (final MapEntry(key: scope, value: refused) in scopes.entries) {
      if (!tokens.scopes.contains(scope)) return Err(refused);
    }
    final address = tokens.claims['email'];
    if (address is! String) return const Err(UnexpectedFailure('no email in id_token'));
    return tokens.grant(address: address, clock: _clock);
  }
}
