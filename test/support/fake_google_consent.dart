import 'package:postino/core/domain/google_consent.dart';
import 'package:postino/core/domain/oauth_grant.dart';
import 'package:postino/core/domain/result.dart';

/// Consent that always succeeds for [address], with fresh tokens each run (unless [failure] is set).
class FakeGoogleConsent() implements GoogleConsent {
  String address = 'ada@gmail.com';
  Failure? failure;
  int runs = 0;
  String? lastLoginHint;
  bool? lastDrive;
  bool? lastRules;

  /// How many times the consent for Drive alone was asked, whatever the answer.
  int drives = 0;

  /// While set, the consent waits for it (the user is on Google's page).
  Future<void>? gate;

  @override
  Future<Result<OAuthGrant>> run({String? loginHint, bool drive = false, bool rules = false}) {
    lastLoginHint = loginHint;
    lastDrive = drive;
    lastRules = rules;
    return _grant([
      'https://mail.google.com/',
      'openid',
      if (drive) 'https://www.googleapis.com/auth/drive.appdata',
      if (rules) 'https://www.googleapis.com/auth/gmail.settings.filters',
    ]);
  }

  @override
  Future<Result<OAuthGrant>> drive() {
    drives++;
    return _grant(['https://www.googleapis.com/auth/drive.appdata', 'openid']);
  }

  Future<Result<OAuthGrant>> _grant(List<String> scopes) async {
    await gate;
    final f = failure;
    if (f != null) return Err(f);
    runs++;
    return Ok(
      OAuthGrant(
        address: address,
        accessToken: 'access-token-$runs',
        refreshToken: 'refresh-token-$runs',
        expiresAt: DateTime.utc(2030),
        scopes: scopes,
      ),
    );
  }
}
