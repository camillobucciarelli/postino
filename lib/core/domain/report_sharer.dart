/// The system share sheet, for a Segnalazione di un problema without an Account (#117) and the exported Impostazioni
/// where there is no Save As (#143); the real one in core/data.
abstract interface class ReportSharer() {
  /// Interfaccia: nessuno stato da costruire.
  this;

  /// Shares [text] as a text file called [name], with [subject] where the target takes one. The file is temporary:
  /// it is deleted at the next start. False when the user backed out, as far as the platform tells.
  Future<bool> share({required String text, required String name, required String subject});
}
