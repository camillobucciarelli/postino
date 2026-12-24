import 'result.dart';

/// «Esporta Impostazioni…» and «Importa Impostazioni…» (#143, ADR 0016): the Impostazioni di Postino in a file the user
/// keeps, for who does not sync them on Drive. In clear, so never with the credentials of the Accounts.
abstract interface class SettingsFileControl() {
  /// Interfaccia: nessuno stato da costruire.
  this;

  /// Writes the Impostazioni where the user picks; a [CancelledFailure] if they back out.
  Future<Result<void>> exportFile();

  /// Merges the file the user picks into the Impostazioni here, by the rules of the sync but never removing an Account
  /// connected here, and never writes it: how many voci changed here. A [CancelledFailure] if they back out; on any
  /// other failure nothing changed here.
  Future<Result<int>> importFile();
}
