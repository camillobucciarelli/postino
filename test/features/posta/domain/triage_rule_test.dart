// Which Regola does what was just done to a card of the Sessione di smistamento (#447).
import 'package:flutter_test/flutter_test.dart';
import 'package:postino/core/domain/account.dart';
import 'package:postino/core/domain/inbox_repository.dart';
import 'package:postino/core/domain/rules/mail_rule.dart';
import 'package:postino/core/domain/rules/rule_content.dart';
import 'package:postino/core/domain/rules/rule_trait.dart';
import 'package:postino/features/posta/domain/triage_outcome.dart';
import 'package:postino/features/posta/domain/triage_rule.dart';

import '../../../support/fake_mail_provider.dart';

InboxEntry _card({String from = 'ada@x.it', String account = 'a'}) => InboxEntry(
  message: msg('1', from: from),
  account: Account(id: account, address: 'me@x.it', provider: ProviderKind.gmail, color: 0, position: 0),
  count: 1,
  unread: true,
);

void main() {
  test('only the Azioni that a Regola can do, by exact address in lower case', () {
    Object contents(TriageOutcome o) => [
      for (final r in triageRules(_card(from: 'Ada@X.it'), o, added: ['L1', 'L2'])) r.content,
    ];
    expect(
      {for (final o in TriageOutcome.values) o: contents(o)},
      {
        TriageOutcome.archived: [RuleContent(from: 'ada@x.it', archive: true)],
        TriageOutcome.read: [RuleContent(from: 'ada@x.it', markRead: true)],
        TriageOutcome.starred: [RuleContent(from: 'ada@x.it', star: true)],
        TriageOutcome.deleted: [RuleContent(from: 'ada@x.it', delete: true)],
        TriageOutcome.labelled: [
          RuleContent(from: 'ada@x.it', labelId: 'L1'),
          RuleContent(from: 'ada@x.it', labelId: 'L2'),
        ],
        for (final o in [TriageOutcome.unstarred, TriageOutcome.snoozed, TriageOutcome.replied, TriageOutcome.skipped])
          o: isEmpty,
      },
    );
  });

  test('another address or another Account is another Regola', () {
    TriageRule rule(InboxEntry card) => triageRules(card, TriageOutcome.archived).single;
    expect(rule(_card()), rule(_card(from: 'ADA@x.it')));
    expect(rule(_card()), isNot(rule(_card(from: 'bea@x.it'))));
    expect(rule(_card()), isNot(rule(_card(account: 'b'))));
  });

  test('none for a sender that a Regola cannot say, nor for the Account itself', () {
    for (final from in ['', 'x.it', '@x.it', 'a b@x.it', 'Me@x.it']) {
      expect(triageRules(_card(from: from), TriageOutcome.archived), isEmpty, reason: from);
    }
  });

  test('a Regola of the list that says the same is known; one that says more, or that is not ours, is not', () {
    final rule = triageRules(_card(), TriageOutcome.archived).single;
    MailRule known(RuleContent c) => MailRule.of('f', c);
    expect(rule.isAmong([known(RuleContent(from: 'Ada@x.it', archive: true))]), isTrue);
    expect(rule.isAmong([known(RuleContent(from: 'ada@x.it', archive: true, star: true))]), isFalse);
    expect(rule.isAmong([known(RuleContent(from: 'ada@x.it', subject: 'x', archive: true))]), isFalse);
    expect(
      rule.isAmong([
        const MailRule(
          id: 'off',
          conditions: [RuleTrait(RuleTraitKind.from, 'ada@x.it')],
          actions: [RuleTrait(RuleTraitKind.archive)],
          editable: false,
          enabled: false,
        ),
      ]),
      isFalse,
    );
  });

  test('a Regola of more Azioni counts as the one that moves the cards', () {
    expect(outcomeOf(RuleContent(from: 'a@b.it', labelId: 'L', archive: true)), TriageOutcome.labelled);
    expect(outcomeOf(RuleContent(from: 'a@b.it', markRead: true, archive: true)), TriageOutcome.archived);
    expect(outcomeOf(RuleContent(from: 'a@b.it', markRead: true, star: true)), TriageOutcome.starred);
    expect(outcomeOf(RuleContent(from: 'a@b.it', markRead: true)), TriageOutcome.read);
    expect(outcomeOf(RuleContent(from: 'a@b.it', delete: true)), TriageOutcome.deleted);
  });
}
