/// The OS's clipboard for a text that is a secret, a Codice di accesso (#466).
abstract interface class SecretClipboard() {
  /// Interfaccia: nessuno stato da costruire.
  this;

  /// Copies [text]; throws when the OS refuses. Also with no window: the button of a notification.
  Future<void> copy(String text);
}
