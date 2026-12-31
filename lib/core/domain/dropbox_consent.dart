import 'oauth_grant.dart';
import 'result.dart';

/// Thin seam over the Dropbox OAuth consent of a Spazio di sincronizzazione (ADR 0026): real one in core/data, fake in
/// widget tests.
abstract interface class DropboxConsent() {
  /// Interfaccia: nessuno stato da costruire.
  this;

  /// Whether this build has a Dropbox App key: without one Dropbox is never offered.
  bool get available;

  /// The consent for Postino's own folder in Dropbox, the only one its token opens. Dropbox keeps the account signed in
  /// in the browser: with [anotherAccount] it signs it out first, so the user can pick another.
  Future<Result<OAuthGrant>> run({bool anotherAccount = false});
}
