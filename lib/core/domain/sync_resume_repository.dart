import 'found_space.dart';
import 'result.dart';

/// «Uso già Postino» (ADR 0026): a device without Accounts takes them from the Spazio di sincronizzazione of another.
/// It never writes the file, nor creates it: a file missing usually means the wrong cloud account.
abstract interface class SyncResumeRepository() {
  /// Interfaccia: nessuno stato da costruire.
  this;

  /// Google's consent for Drive alone, then what its space holds; only [OpenSpace.resume] saves anything.
  /// [PlainSettingsFailure], [NewerSettingsFailure] and [IntegrityFailure] (damaged) when the file is not one to pair
  /// with; the failures of the consent and of the read otherwise.
  Future<Result<FoundSpace>> connectDrive();

  /// Whether the voci here name an Account this Postino can show: after a cycle, whether the file brings any to wait for.
  Future<bool> hasSyncedAccounts();
}
