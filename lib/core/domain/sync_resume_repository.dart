import 'found_space.dart';
import 'result.dart';
import 's3_access.dart';
import 'sync_space.dart';

/// «Uso già Postino» (ADR 0026): a device without Accounts takes them from the Spazio di sincronizzazione of another.
/// It never writes the file, nor creates it: a file missing usually means the wrong cloud account.
abstract interface class SyncResumeRepository() {
  /// Interfaccia: nessuno stato da costruire.
  this;

  /// The consent of [service] for its file alone, then what its space holds; only [OpenSpace.resume] saves anything.
  /// [PlainSettingsFailure], [NewerSettingsFailure] and [IntegrityFailure] (damaged) when the file is not one to pair
  /// with; the failures of the consent and of the read otherwise. [anotherAccount] when the user wants to pick another
  /// cloud account than the one just tried.
  Future<Result<FoundSpace>> connect(SyncService service, {bool anotherAccount = false});

  /// As [connect], for the bucket of [access]: tried first, and what is wrong with it is the failure. When [cancel]
  /// completes first the result is a [CancelledFailure].
  Future<Result<FoundSpace>> connectBucket(S3Access access, {Future<void>? cancel});

  /// Whether the voci here name an Account this Postino can show: after a cycle, whether the file brings any to wait for.
  Future<bool> hasSyncedAccounts();
}
