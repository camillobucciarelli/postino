import 'oauth_grant.dart';
import 'result.dart';
import 'sync_space.dart';

/// The consent of the services that can host a Spazio di sincronizzazione (ADR 0026), each for its file alone.
abstract interface class SpaceConsent() {
  /// Interfaccia: nessuno stato da costruire.
  this;

  /// The services this build can connect, in the order the user sees them.
  List<SyncService> get services;

  /// The consent of [service], which must have one (S3 has keys instead), in the system browser; [anotherAccount] when the user wants to pick another cloud account
  /// than the one signed in there. [CancelledFailure] when the user backs out, [DriveScopeFailure] when Google does not
  /// grant Drive.
  Future<Result<OAuthGrant>> run(SyncService service, {bool anotherAccount = false});
}
