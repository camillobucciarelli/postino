import '../../domain/message.dart';
import '../../domain/rules/mail_rule.dart';
import '../../domain/rules/rule_content.dart';
import '../../domain/rules/rule_text.dart';
import '../../domain/rules/rule_trait.dart';
import 'graph_rule_stars.dart';

/// Between the rules of Outlook (`messageRule`) and the Regole. [archiveId] is the folder Archivio, null when the mailbox
/// has none yet; [systemLabels] are the system Etichette by folder id.
class const GraphRuleCodec({required final String? archiveId, required final Map<String, String> systemLabels}) {
  /// What Postino writes, so what an edit must clear when the new content does not say it.
  static const _conditionKeys = [
    'fromAddresses',
    'senderContains',
    'sentToAddresses',
    'recipientContains',
    'subjectContains',
    'hasAttachments',
  ];
  static const _actionKeys = ['moveToFolder', 'assignCategories', 'markAsRead', 'delete'];

  /// The Regola a rule is. Editable only when Postino can say all of it: written again, it would be the same.
  MailRule decode(Map<String, dynamic> rule) {
    final conditions = _set(rule['conditions']);
    final exceptions = _set(rule['exceptions']);
    final actions = _set(rule['actions']);
    final stops = actions.remove('stopProcessingRules') == true;
    final id = rule['id'] as String;
    final shownConditions = [
      for (final MapEntry(:key, :value) in conditions.entries) ..._condition(key, value),
      if (exceptions.isNotEmpty) const RuleTrait(RuleTraitKind.otherCondition),
      if (conditions.isEmpty && exceptions.isEmpty) const RuleTrait(RuleTraitKind.everyMessage),
    ];
    final shownActions = [
      for (final MapEntry(:key, :value) in actions.entries) ..._action(key, value),
      if (actions.isEmpty) const RuleTrait(RuleTraitKind.otherAction),
    ];
    final content = RuleContent.fromTraits([...shownConditions, ...shownActions]);
    final enabled = rule['isEnabled'] != false;
    final editable =
        enabled &&
        rule['isReadOnly'] != true &&
        rule['hasError'] != true &&
        conditions.isNotEmpty &&
        exceptions.isEmpty &&
        actions.isNotEmpty &&
        isPlainContent(content) &&
        _text(conditionsOf(content)) == _text(conditions) &&
        _text(actionsOf(content)) == _text(actions);
    return editable
        ? MailRule.of(id, content, stops: stops)
        : MailRule(
            id: id,
            conditions: shownConditions,
            actions: shownActions,
            editable: false,
            enabled: enabled,
            stops: stops,
          );
  }

  /// [content] as Outlook gives it back: a domain always with its «@», so that `acme.com` never takes `notacme.com`.
  static RuleContent kept(RuleContent content) => RuleContent(
    from: _address(content.from),
    to: _address(content.to),
    subject: content.subject,
    hasAttachment: content.hasAttachment,
    labelId: content.labelId,
    archive: content.archive,
    star: content.star,
    markRead: content.markRead,
    delete: content.delete,
  );

  static String _address(String text) =>
      text.isEmpty || text.contains('@') ? text.toLowerCase() : '@$text'.toLowerCase();

  /// The `conditions` that say [content]; with [clear], also the others Postino knows, emptied.
  Map<String, Object?> conditionsOf(RuleContent content, {bool clear = false}) => {
    if (clear)
      for (final k in _conditionKeys) k: null,
    if (content.from case final from when from.isNotEmpty)
      if (from.startsWith('@')) 'senderContains': [from] else 'fromAddresses': [_recipient(from)],
    if (content.to case final to when to.isNotEmpty)
      if (to.startsWith('@')) 'recipientContains': [to] else 'sentToAddresses': [_recipient(to)],
    if (content.subject.isNotEmpty) 'subjectContains': [content.subject],
    if (content.hasAttachment) 'hasAttachments': true,
  };

  /// The `actions` that say [content]; with [clear], also the others Postino knows, emptied. The Stella is a category
  /// that the sync turns into the flag ([GraphRuleStars]): Outlook's rules cannot flag.
  Map<String, Object?> actionsOf(RuleContent content, {bool clear = false}) => {
    if (clear)
      for (final k in _actionKeys) k: null,
    'moveToFolder': ?content.labelId ?? (content.archive ? archiveId : null),
    if (content.star) 'assignCategories': [GraphRuleStars.category],
    if (content.markRead) 'markAsRead': true,
    if (content.delete) 'delete': true,
  };

  static Map<String, Object?> _recipient(String address) => {
    'emailAddress': {'address': address},
  };

  Iterable<RuleTrait> _condition(String key, Object value) => switch ((key, value)) {
    ('fromAddresses', final List<dynamic> l) => l.map((r) => RuleTrait(RuleTraitKind.from, _addressOf(r))),
    ('senderContains', final List<dynamic> l) => l.map((v) => RuleTrait(RuleTraitKind.from, '$v')),
    ('sentToAddresses', final List<dynamic> l) => l.map((r) => RuleTrait(RuleTraitKind.to, _addressOf(r))),
    ('recipientContains', final List<dynamic> l) => l.map((v) => RuleTrait(RuleTraitKind.to, '$v')),
    ('subjectContains', final List<dynamic> l) => l.map((v) => RuleTrait(RuleTraitKind.subject, '$v')),
    ('bodyContains' || 'bodyOrSubjectContains', final List<dynamic> l) => l.map(
      (v) => RuleTrait(RuleTraitKind.words, '$v'),
    ),
    ('hasAttachments', true) => const [RuleTrait(RuleTraitKind.hasAttachment)],
    _ => const [RuleTrait(RuleTraitKind.otherCondition)],
  };

  Iterable<RuleTrait> _action(String key, Object value) => switch ((key, value)) {
    ('moveToFolder', final String id) when id == archiveId => const [RuleTrait(RuleTraitKind.archive)],
    ('moveToFolder', final String id) => [
      switch (systemLabels[id]) {
        null => RuleTrait(RuleTraitKind.applyLabel, id),
        trashLabelId => const RuleTrait(RuleTraitKind.delete),
        _ => const RuleTrait(RuleTraitKind.otherAction),
      },
    ],
    ('assignCategories', final List<dynamic> l) => l.map(
      (c) => RuleTrait(c == GraphRuleStars.category ? RuleTraitKind.star : RuleTraitKind.otherAction),
    ),
    ('markAsRead', true) => const [RuleTrait(RuleTraitKind.markRead)],
    ('delete', true) => const [RuleTrait(RuleTraitKind.delete)],
    ('forwardTo' || 'redirectTo' || 'forwardAsAttachmentTo', final List<dynamic> l) => l.map(
      (r) => RuleTrait(RuleTraitKind.forward, _addressOf(r)),
    ),
    _ => const [RuleTrait(RuleTraitKind.otherAction)],
  };

  static String _addressOf(Object? recipient) => switch (recipient) {
    {'emailAddress': {'address': final String a}} => a.toLowerCase(),
    _ => '',
  };

  /// What [part] of a rule says: Outlook may answer the properties not used as null, false or empty.
  static Map<String, Object> _set(Object? part) => {
    for (final MapEntry(:key, :value) in (part as Map<String, dynamic>? ?? const {}).entries)
      if (value != null && value != false && !(value is List && value.isEmpty) && !key.startsWith('@'))
        key: value as Object,
  };

  /// [part] as a text to compare: its keys in order, the recipients by address alone.
  static String _text(Map<String, Object?> part) => [
    for (final key in part.keys.toList()..sort())
      '$key=${switch (part[key]) {
        final List<dynamic> l => [for (final v in l) v is Map ? _addressOf(v) : v],
        final v => v,
      }}',
  ].join('\n');
}
