import 'package:equatable/equatable.dart';

/// Where a Messaggio lives: the attribute Archivia, Elimina, Ripristina and Posticipa change.
enum Placement() {
  /// Nella posta in arrivo.
  inbox,

  /// Archiviato: fuori dalla posta in arrivo, non nel Cestino.
  archive,

  /// Nel Cestino.
  trash,

  /// Nell'Etichetta Posticipati, in attesa del suo momento di ritorno (#443).
  snoozed,

  /// Eliminato definitivamente (#378): non è più sul Provider. Nessun messaggio ha questo valore: lo vuole solo
  /// [DeletePermanently].
  deleted,
}

/// An Azione v1 on a Messaggio (ADR 0008): the attribute it changes and the value the user wants for it.
/// The offline queue keeps one voce per message and [attribute]: Azioni on the same one merge.
sealed class const MailAction() extends Equatable {
  /// Costruttore delle varianti.
  this;

  /// The attribute it changes: [readAttribute], [starredAttribute], [placementAttribute] or [labelAttribute].
  String get attribute;

  /// The value it wants: a [bool], or a [Placement] for [placementAttribute].
  Object get wanted;

  /// Whether the Provider's [current] value stops the Azione, queued when it was [expected] (null: forced): nothing is
  /// written then. The one rule of the adapters, asked once [current] is not already [wanted].
  bool stoppedBy(Object current, {required Object? expected}) => expected != null && current != expected;

  @override
  List<Object?> get props => [attribute, wanted];
}

/// The attribute of [MarkRead] and [MarkUnread].
const readAttribute = 'read';

/// The attribute of [Star] and [Unstar].
const starredAttribute = 'starred';

/// The attribute of [Archive], [Delete], [DeletePermanently], [Restore] and [Snooze].
const placementAttribute = 'placement';

/// The attribute of [ApplyLabel] and [RemoveLabel] for the Etichetta [labelId].
String labelAttribute(String labelId) => '$_labelPrefix$labelId';

/// The Etichetta of a [labelAttribute]; null for the other attributes.
String? labelIdOf(String attribute) =>
    attribute.startsWith(_labelPrefix) ? attribute.substring(_labelPrefix.length) : null;

const _labelPrefix = 'label:';

/// Segna come letto.
final class const MarkRead() extends MailAction {
  /// Crea l'Azione.
  this;

  @override
  String get attribute => readAttribute;

  @override
  bool get wanted => true;
}

/// Segna come non letto.
final class const MarkUnread() extends MailAction {
  /// Crea l'Azione.
  this;

  @override
  String get attribute => readAttribute;

  @override
  bool get wanted => false;
}

/// Stella.
final class const Star() extends MailAction {
  /// Crea l'Azione.
  this;

  @override
  String get attribute => starredAttribute;

  @override
  bool get wanted => true;
}

/// Togli Stella.
final class const Unstar() extends MailAction {
  /// Crea l'Azione.
  this;

  @override
  String get attribute => starredAttribute;

  @override
  bool get wanted => false;
}

/// Archivia.
final class const Archive() extends MailAction {
  /// Crea l'Azione.
  this;

  @override
  String get attribute => placementAttribute;

  @override
  Placement get wanted => Placement.archive;
}

/// Elimina: moves the message to the Cestino; it never meets a Conflitto (ADR 0008).
final class const Delete() extends MailAction {
  /// Crea l'Azione.
  this;

  @override
  String get attribute => placementAttribute;

  @override
  Placement get wanted => Placement.trash;

  @override
  bool stoppedBy(Object current, {required Object? expected}) => false;
}

/// Elimina definitivamente (#378): the message, which must be in the Cestino, is gone for good. It has no Annulla and
/// is no Azione configurabile: the user confirms it each time. Out of the Cestino on the Provider, nothing is deleted
/// whatever was expected, and it is no Conflitto (ADR 0008).
final class const DeletePermanently() extends MailAction {
  /// Crea l'Azione.
  this;

  @override
  String get attribute => placementAttribute;

  @override
  Placement get wanted => Placement.deleted;

  @override
  bool stoppedBy(Object current, {required Object? expected}) => current != Placement.trash;
}

/// Posticipa (#443): out of the posta in arrivo into Posticipati until its moment. Only messages in the posta in arrivo
/// move: a reply in Inviati stays where it is.
final class const Snooze([
  /// Il momento di ritorno della Conversazione; null in un'Azione riletta dalla coda, che non lo conserva: sta nelle
  /// Impostazioni di Postino (ADR 0004).
  final DateTime? until,
]) extends MailAction {
  /// Crea l'Azione.
  this;

  @override
  String get attribute => placementAttribute;

  @override
  Placement get wanted => Placement.snoozed;

  @override
  List<Object?> get props => [...super.props, until];
}

/// Ripristina (#372, #443): from the Cestino or from Posticipati back to the Posta in arrivo.
// ponytail: always the inbox, the folder it came from is not stored; store it if users miss it.
final class const Restore({
  /// Anche un messaggio archiviato, non solo uno nel Cestino o in Posticipati: l'Annulla di un'Archivia già partita (#442).
  final bool archivedToo = false,
}) extends MailAction {
  /// Crea l'Azione.
  this;

  @override
  String get attribute => placementAttribute;

  @override
  Placement get wanted => Placement.inbox;

  @override
  List<Object?> get props => [...super.props, archivedToo];
}

/// Applica Etichetta.
final class const ApplyLabel(
  /// Id dell'Etichetta lato Provider.
  final String labelId,
) extends MailAction {
  /// Crea l'Azione.
  this;

  @override
  String get attribute => labelAttribute(labelId);

  @override
  bool get wanted => true;
}

/// Togli Etichetta.
final class const RemoveLabel(
  /// Id dell'Etichetta lato Provider.
  final String labelId,
) extends MailAction {
  /// Crea l'Azione.
  this;

  @override
  String get attribute => labelAttribute(labelId);

  @override
  bool get wanted => false;
}
