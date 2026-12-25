import '../../domain/message.dart';
import '../../domain/rules/mail_rule.dart';
import '../../domain/rules/rule_content.dart';
import '../../domain/rules/rule_text.dart';
import '../../domain/rules/rule_trait.dart';

/// The Regola a filter of `users.settings.filters` is. Editable only when Postino can say all of it: anything it
/// does not know, a field added by Google included, makes it one to change on Gmail only.
MailRule ruleOfFilter(Map<String, dynamic> filter) {
  final criteria = filter['criteria'] as Map<String, dynamic>? ?? const {};
  final action = filter['action'] as Map<String, dynamic>? ?? const {};
  final conditions = [
    for (final MapEntry(:key, :value) in criteria.entries)
      if (value != null && value != '' && value != false && value != 0 && value != 'unspecified')
        switch ((key, value)) {
          ('from', final String v) => RuleTrait(RuleTraitKind.from, v),
          ('to', final String v) => RuleTrait(RuleTraitKind.to, v),
          ('subject', final String v) => RuleTrait(RuleTraitKind.subject, v),
          ('hasAttachment', true) => const RuleTrait(RuleTraitKind.hasAttachment),
          ('query', final String v) => RuleTrait(RuleTraitKind.words, v),
          ('negatedQuery', final String v) => RuleTrait(RuleTraitKind.withoutWords, v),
          _ => const RuleTrait(RuleTraitKind.otherCondition),
        },
  ];
  final actions = [
    for (final MapEntry(:key, :value) in action.entries)
      ...switch ((key, value)) {
        ('addLabelIds', final List<dynamic> ids) => ids.map(_added),
        ('removeLabelIds', final List<dynamic> ids) => ids.map(_removed),
        ('forward', '') || (_, null) => const <RuleTrait>[],
        ('forward', final String to) => [RuleTrait(RuleTraitKind.forward, to)],
        _ => const [RuleTrait(RuleTraitKind.otherAction)],
      },
  ];
  final id = filter['id'] as String;
  final content = RuleContent.fromTraits([...conditions, ...actions]);
  final rule = MailRule.of(id, content);
  // Read back as Postino would write it: a difference is something it cannot say (two Etichette, Cestino and more).
  final same =
      rule.conditions.isNotEmpty &&
      rule.actions.isNotEmpty &&
      _sameTraits(rule.conditions, conditions) &&
      _sameTraits(rule.actions, actions);
  return same && _plain(content) ? rule : MailRule(id: id, conditions: conditions, actions: actions, editable: false);
}

bool _sameTraits(List<RuleTrait> a, List<RuleTrait> b) => a.length == b.length && a.toSet().containsAll(b);

bool _plain(RuleContent c) =>
    (c.from.isEmpty || isAddressOrDomain(c.from)) &&
    (c.to.isEmpty || isAddressOrDomain(c.to)) &&
    (c.subject.isEmpty || isPlainSubject(c.subject));

RuleTrait _added(dynamic id) => switch (id) {
  starredLabelId => const RuleTrait(RuleTraitKind.star),
  trashLabelId => const RuleTrait(RuleTraitKind.delete),
  // The ids of the system labels are uppercase.
  final String l when l != l.toUpperCase() => RuleTrait(RuleTraitKind.applyLabel, l),
  _ => const RuleTrait(RuleTraitKind.otherAction),
};

RuleTrait _removed(dynamic id) => switch (id) {
  inboxLabelId => const RuleTrait(RuleTraitKind.archive),
  'UNREAD' => const RuleTrait(RuleTraitKind.markRead),
  _ => const RuleTrait(RuleTraitKind.otherAction),
};

/// The body of `filters.create` for [content].
Map<String, dynamic> filterOf(RuleContent content) => {
  'criteria': {
    if (content.from.isNotEmpty) 'from': content.from,
    if (content.to.isNotEmpty) 'to': content.to,
    if (content.subject.isNotEmpty) 'subject': content.subject,
    if (content.hasAttachment) 'hasAttachment': true,
  },
  'action': labelChangesOf(content),
};

/// The Azioni of [content] as labels to add and to remove, for a filter and for `messages.batchModify`.
Map<String, List<String>> labelChangesOf(RuleContent content) {
  final add = [?content.labelId, if (content.star) starredLabelId, if (content.delete) trashLabelId];
  final remove = [if (content.archive) inboxLabelId, if (content.markRead) 'UNREAD'];
  return {if (add.isNotEmpty) 'addLabelIds': add, if (remove.isNotEmpty) 'removeLabelIds': remove};
}

/// Gmail's `q` for the conditions of [content]. A filter's `to` takes Cc and Bcc too. The texts are plain
/// (`rule_text.dart`), so none is an operator.
String filterQuery(RuleContent content) => [
  if (content.from.isNotEmpty) 'from:${content.from}',
  if (content.to case final to when to.isNotEmpty) '{to:$to cc:$to bcc:$to}',
  if (content.subject.isNotEmpty) 'subject:"${content.subject}"',
  if (content.hasAttachment) 'has:attachment',
].join(' ');
