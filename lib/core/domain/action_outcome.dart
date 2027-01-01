/// What the Provider answers to a conditional Azione (`MailProvider.applyAction`, ADR 0008).
sealed class const ActionOutcome() {
  /// Costruttore delle varianti.
  this;
}

/// Applicata: the Provider had the expected value, or [already] the wanted one and nothing was written.
final class const ActionApplied({
  /// The Provider had the wanted value before the Azione: nothing was written.
  final bool already = false,
}) extends ActionOutcome {
  /// Crea l'esito.
  this;
}

/// Conflitto: the attribute was changed elsewhere to [providerValue]; nothing was written. To Elimina definitivamente
/// (#378) it says that the message is not in the Cestino, and never becomes a Conflitto.
final class const ActionConflict(
  /// The value the Provider has: a `bool`, or a `Placement`.
  final Object providerValue, {

  /// The id the message has now, when the Provider's ids change as a message moves (IMAP) and it was found under
  /// another one than the Azione was queued with: the Conflitto is kept under it.
  final String? movedTo,
}) extends ActionOutcome {
  /// Crea l'esito.
  this;
}

/// Messaggio sparito: it no longer exists on the Provider. To Elimina definitivamente (#378) also that it has another
/// id now and is not in the Cestino, or not for sure: nothing was deleted, and the sync brings it under that id.
final class const ActionMessageGone() extends ActionOutcome {
  /// Crea l'esito.
  this;
}
