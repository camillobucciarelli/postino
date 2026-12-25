import 'package:equatable/equatable.dart';

import 'rule_trait.dart';

/// What a Regola made in Postino says: its conditions, all of which must hold, and its Azioni (ADR 0010). Empty
/// strings are conditions not used. [delete] stands alone: the constructor drops the other Azioni.
class const RuleContent._({
  /// Il mittente: un indirizzo o un dominio.
  required final String from,

  /// Un destinatario: un indirizzo o un dominio.
  required final String to,

  /// Parole nell'oggetto.
  required final String subject,

  /// C'è un allegato.
  required final bool hasAttachment,

  /// L'Etichetta da applicare, se c'è.
  required final String? labelId,

  /// Archivia.
  required final bool archive,

  /// Mette la Stella.
  required final bool star,

  /// Segna come letto.
  required final bool markRead,

  /// Sposta nel Cestino.
  required final bool delete,
}) extends Equatable {
  /// Crea il contenuto di una Regola.
  factory({
    String from = '',
    String to = '',
    String subject = '',
    bool hasAttachment = false,
    String? labelId,
    bool archive = false,
    bool star = false,
    bool markRead = false,
    bool delete = false,
  }) => RuleContent._(
    from: from.trim(),
    to: to.trim(),
    subject: subject.trim().replaceAll(RegExp(r'\s+'), ' '),
    hasAttachment: hasAttachment,
    labelId: delete ? null : labelId,
    archive: archive && !delete,
    star: star && !delete,
    markRead: markRead && !delete,
    delete: delete,
  );

  /// The content the [traits] of an editable Regola describe.
  factory fromTraits(Iterable<RuleTrait> traits) {
    final values = {for (final t in traits) t.kind: t.value};
    return RuleContent(
      from: values[RuleTraitKind.from] ?? '',
      to: values[RuleTraitKind.to] ?? '',
      subject: values[RuleTraitKind.subject] ?? '',
      hasAttachment: values.containsKey(RuleTraitKind.hasAttachment),
      labelId: values[RuleTraitKind.applyLabel],
      archive: values.containsKey(RuleTraitKind.archive),
      star: values.containsKey(RuleTraitKind.star),
      markRead: values.containsKey(RuleTraitKind.markRead),
      delete: values.containsKey(RuleTraitKind.delete),
    );
  }

  /// A copy with the Azioni, or `hasAttachment`, changed; a null [labelId] leaves it, one that gives null removes it.
  RuleContent copyWith({
    bool? hasAttachment,
    String? Function()? labelId,
    bool? archive,
    bool? star,
    bool? markRead,
    bool? delete,
  }) => RuleContent(
    from: from,
    to: to,
    subject: subject,
    hasAttachment: hasAttachment ?? this.hasAttachment,
    labelId: labelId == null ? this.labelId : labelId(),
    archive: archive ?? this.archive,
    star: star ?? this.star,
    markRead: markRead ?? this.markRead,
    delete: delete ?? this.delete,
  );

  /// Its conditions, in the order they are shown.
  List<RuleTrait> get conditions => [
    if (from.isNotEmpty) RuleTrait(RuleTraitKind.from, from),
    if (to.isNotEmpty) RuleTrait(RuleTraitKind.to, to),
    if (subject.isNotEmpty) RuleTrait(RuleTraitKind.subject, subject),
    if (hasAttachment) const RuleTrait(RuleTraitKind.hasAttachment),
  ];

  /// Its Azioni, in the order they are shown.
  List<RuleTrait> get actions => [
    if (labelId case final id?) RuleTrait(RuleTraitKind.applyLabel, id),
    if (archive) const RuleTrait(RuleTraitKind.archive),
    if (star) const RuleTrait(RuleTraitKind.star),
    if (markRead) const RuleTrait(RuleTraitKind.markRead),
    if (delete) const RuleTrait(RuleTraitKind.delete),
  ];

  @override
  List<Object?> get props => [from, to, subject, hasAttachment, labelId, archive, star, markRead, delete];
}
