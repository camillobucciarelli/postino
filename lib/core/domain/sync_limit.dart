/// What bounds a sync in the background on iOS (#427): an adapter that reads a folder at a time reads the Etichette of
/// [first] right after the inbox, and past [until] returns what it has read, the rest left to the next sync
/// (ADR 0008). The inbox is always read whole. The other adapters ask only for what changed, and ignore it.
class const SyncLimit({
  /// When to stop reading.
  required final DateTime until,

  /// The ids of the Etichette that notify.
  final Set<String> first = const {},
}) {
  /// Crea il limite.
  this;
}
