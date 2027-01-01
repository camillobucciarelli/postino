import 'package:equatable/equatable.dart';

import '../../../core/domain/inbox_repository.dart';
import '../../../core/domain/mailbox.dart';
import '../../../core/domain/rules/mail_rule.dart';
import '../../../core/domain/rules/rule_content.dart';
import '../../../core/domain/rules/rule_text.dart';
import '../../../core/domain/rules/rule_trait.dart';
import 'triage_outcome.dart';

/// A Regola of an Account, as the Sessione di smistamento offers and creates it (#447). Two that say the same are equal.
class const TriageRule(
  /// Id dell'Account.
  final String accountId,

  /// Cosa dice.
  final RuleContent content,
) extends Equatable {
  /// Whether one of [known], the latest list read, already says it; the address in any case.
  bool isAmong(List<MailRule> known) => known.any((r) => r.editable && _lowered(r.content) == _lowered(content));

  static RuleContent _lowered(RuleContent c) => RuleContent.fromTraits([
    for (final t in [...c.conditions, ...c.actions])
      t.kind == RuleTraitKind.from ? RuleTrait(t.kind, t.value.toLowerCase()) : t,
  ]);

  @override
  List<Object?> get props => [accountId, content];
}

/// The Regole that would do to every mail of [card]'s sender, by exact address, what was just done to it: one, or one
/// for each of the Etichette [added]. None for what a Regola cannot do, nor for a card whose latest message is the
/// Account's own.
List<TriageRule> triageRules(InboxEntry card, TriageOutcome outcome, {Iterable<String> added = const []}) {
  final sender = parseMailbox(card.message.from).address.toLowerCase();
  if (!sender.contains('@') ||
      sender.startsWith('@') ||
      !isAddressOrDomain(sender) ||
      sender == card.account.address.toLowerCase()) {
    return const [];
  }
  return [
    for (final content in switch (outcome) {
      TriageOutcome.archived => [RuleContent(from: sender, archive: true)],
      TriageOutcome.read => [RuleContent(from: sender, markRead: true)],
      TriageOutcome.starred => [RuleContent(from: sender, star: true)],
      TriageOutcome.deleted => [RuleContent(from: sender, delete: true)],
      TriageOutcome.labelled => [for (final l in added) RuleContent(from: sender, labelId: l)],
      TriageOutcome.unstarred ||
      TriageOutcome.snoozed ||
      TriageOutcome.replied ||
      TriageOutcome.skipped => const <RuleContent>[],
    })
      TriageRule(card.account.id, content),
  ];
}

/// What [rule] did to the cards it took, for the counts: its Azione that changes their place, or the first one.
TriageOutcome outcomeOf(RuleContent rule) => rule.delete
    ? TriageOutcome.deleted
    : rule.labelId != null
    ? TriageOutcome.labelled
    : rule.archive
    ? TriageOutcome.archived
    : rule.star
    ? TriageOutcome.starred
    : TriageOutcome.read;
