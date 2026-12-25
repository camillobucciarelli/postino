import '../../../core/domain/message.dart';
import '../../../core/domain/rules/rule_trait.dart';
import '../../../i18n/strings.g.dart';

/// [traits] as one line, «Da: @acme.com · ha allegato»: the conditions or the Azioni of a Regola, [separator] between
/// them. [labels] name the Etichette.
String ruleTraitsText(Translations t, List<RuleTrait> traits, List<Label> labels, {required String separator}) {
  final text = [for (final trait in traits) _text(t, trait, labels)].join(separator);
  return text.isEmpty ? text : text[0].toUpperCase() + text.substring(1);
}

/// The name of the Etichetta [id].
String ruleLabelName(Translations t, String id, List<Label> labels) =>
    labels.where((l) => l.id == id).firstOrNull?.name ?? t.regole.unknownLabel;

String _text(Translations t, RuleTrait trait, List<Label> labels) {
  final r = t.regole.trait;
  final value = trait.value;
  return switch (trait.kind) {
    RuleTraitKind.from => r.from(value: value),
    RuleTraitKind.to => r.to(value: value),
    RuleTraitKind.subject => r.subject(value: value),
    RuleTraitKind.hasAttachment => r.hasAttachment,
    RuleTraitKind.everyMessage => r.everyMessage,
    RuleTraitKind.words => r.words(value: value),
    RuleTraitKind.withoutWords => r.withoutWords(value: value),
    RuleTraitKind.otherCondition => r.otherCondition,
    RuleTraitKind.applyLabel => r.applyLabel(value: ruleLabelName(t, value, labels)),
    RuleTraitKind.archive => r.archive,
    RuleTraitKind.star => r.star,
    RuleTraitKind.markRead => r.markRead,
    RuleTraitKind.delete => r.delete,
    RuleTraitKind.forward => r.forward(value: value),
    RuleTraitKind.otherAction => r.otherAction,
  };
}
