import 'package:postino/core/domain/dropbox_consent.dart';
import 'package:postino/core/domain/oauth_grant.dart';
import 'package:postino/core/domain/result.dart';

/// Consent that always succeeds for [address], with fresh tokens each run (unless [failure] is set).
class FakeDropboxConsent() implements DropboxConsent {
  @override
  bool available = true;
  String address = 'ada@dropbox.example';
  Failure? failure;

  /// Whether each run asked for another account.
  final runs = <bool>[];

  /// While set, the consent waits for it (the user is on Dropbox's page).
  Future<void>? gate;

  @override
  Future<Result<OAuthGrant>> run({bool anotherAccount = false}) async {
    runs.add(anotherAccount);
    await gate;
    if (failure case final f?) return Err(f);
    return Ok(
      OAuthGrant(
        address: address,
        accessToken: 'dropbox-access-token-${runs.length}',
        refreshToken: 'dropbox-refresh-token-${runs.length}',
        expiresAt: DateTime.utc(2030),
        scopes: const ['account_info.read', 'files.content.read', 'files.content.write'],
      ),
    );
  }
}
