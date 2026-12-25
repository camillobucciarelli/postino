import 'package:equatable/equatable.dart';

/// What one condition or one Azione of a Regola is about. The first ones are those Postino offers (ADR 0010); the
/// others come from Regole made on the Provider's site, which Postino only shows.
enum RuleTraitKind() {
  /// Condizione: il mittente.
  from,

  /// Condizione: un destinatario.
  to,

  /// Condizione: parole nell'oggetto.
  subject,

  /// Condizione: c'è un allegato.
  hasAttachment,

  /// Azione: applica l'Etichetta con l'id dato.
  applyLabel,

  /// Azione: archivia.
  archive,

  /// Azione: mette la Stella.
  star,

  /// Azione: segna come letto.
  markRead,

  /// Azione: sposta nel Cestino.
  delete,

  /// Solo sul Provider, condizione: vale per ogni messaggio.
  everyMessage,

  /// Solo sul Provider, condizione: contiene le parole.
  words,

  /// Solo sul Provider, condizione: non contiene le parole.
  withoutWords,

  /// Solo sul Provider, azione: inoltra a un indirizzo.
  forward,

  /// Solo sul Provider: una condizione che Postino non sa descrivere.
  otherCondition,

  /// Solo sul Provider: un'azione che Postino non sa descrivere.
  otherAction,
}

/// One condition or one Azione of a Regola, with its [value] (an address, the words, the id of an Etichetta) if any.
class const RuleTrait(
  /// Di cosa si tratta.
  final RuleTraitKind kind, [

  /// Il valore, vuoto quando non serve.
  final String value = '',
]) extends Equatable {
  /// Crea la condizione o l'Azione.
  this;

  @override
  List<Object?> get props => [kind, value];
}
