import 'oauth_grant.dart';
import 'result.dart';

/// Thin seam over the Google OAuth consent (real one in core/data, fake in widget tests).
abstract interface class GoogleConsent() {
  /// Interfaccia: nessuno stato da costruire.
  this;

  /// The consent for the mail of a Gmail Account; [loginHint] preselects the Google account, for the reconnection of a
  /// Da ricollegare one. [rules] asks also for the scope that changes the Gmail filters (ADR 0010); without it,
  /// [RulesScopeFailure]. [drive] only keeps `drive.appdata` on an Account that has it from a Postino before ADR 0026;
  /// without it, [DriveScopeFailure]. Each scope to keep must be asked again: Google does not promise an installed app
  /// those already granted.
  Future<Result<OAuthGrant>> run({String? loginHint, bool drive = false, bool rules = false});

  /// The consent for a Spazio di sincronizzazione (ADR 0026): `drive.appdata` alone, never the mail nor the scopes
  /// already granted. The user picks the Google account; without Drive the result is [DriveScopeFailure].
  Future<Result<OAuthGrant>> drive();
}
