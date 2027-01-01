// The Sessione di smistamento (#442): which cards, in which order, going on and back.
import 'package:flutter_test/flutter_test.dart';
import 'package:postino/core/domain/account.dart';
import 'package:postino/core/domain/inbox_repository.dart';
import 'package:postino/core/domain/rules/rule_content.dart';
import 'package:postino/features/posta/domain/triage_outcome.dart';
import 'package:postino/features/posta/domain/triage_passed.dart';
import 'package:postino/features/posta/domain/triage_rule.dart';
import 'package:postino/features/posta/domain/triage_session.dart';

import '../../../support/fake_mail_provider.dart';

const _account = Account(id: 'a', address: 'me@example.com', provider: ProviderKind.gmail, color: 0, position: 0);

InboxEntry _entry(String id, {bool unread = true}) => InboxEntry(
  message: msg(id, isRead: !unread),
  account: _account,
  count: 1,
  unread: unread,
);

Future<bool> _nothing() async => true;

List<String> _ids(List<InboxEntry> cards) => [for (final e in cards) e.message.id];

void main() {
  final start = DateTime.utc(2026, 12, 24);
  TriageSession session(List<String> ids) => TriageSession([for (final id in ids) _entry(id)], startedAt: start);

  test('the deck is what is da leggere, the oldest first', () {
    final inbox = [_entry('new'), _entry('read', unread: false), _entry('old')];
    expect(_ids(TriageSession.deck(inbox, passed: (_) => false)), ['old', 'new']);
  });

  test('a Sessione left halfway starts after what it went past; past everything, from the first', () {
    final passed = TriagePassed();
    final inbox = [_entry('c'), _entry('b'), _entry('a')];
    passed.add(inbox.last);
    expect(_ids(TriageSession.deck(inbox, passed: passed.contains)), ['b', 'c']);
    inbox.forEach(passed.add);
    expect(_ids(TriageSession.deck(inbox, passed: passed.contains)), ['a', 'b', 'c']);
    passed.remove(inbox.last);
    expect(_ids(TriageSession.deck(inbox, passed: passed.contains)), ['a']);
    passed
      ..add(inbox.last)
      ..clear();
    expect(inbox.any(passed.contains), isFalse);
  });

  test('goes on card by card, over the ones gone meanwhile, and counts', () {
    final s = session(['1', '2', '3']);
    expect((s.current!.message.id, s.number, s.done, s.behind, s.canUndo), ('1', 1, 0, 2, false));
    s.pass(TriageOutcome.archived, undo: _nothing, still: (e) => e.message.id != '2');
    expect((s.current!.message.id, s.number, s.done, s.behind), ('3', 3, 2, 0));
    s.pass(TriageOutcome.archived, undo: _nothing, still: (_) => true);
    expect((s.current, s.number, s.done, s.behind), (null, 3, 3, 0));
    expect(s.counts, {TriageOutcome.archived: 2});
  });

  test('Annulla goes back to the card of each step, to the first', () async {
    final s = session(['1', '2', '3']);
    final undone = <String>[];
    var works = false;
    Future<bool> Function() undo(String id) => () async {
      if (works) undone.add(id);
      return works;
    };
    s
      ..pass(TriageOutcome.archived, undo: undo('1'), still: (e) => e.message.id != '2')
      ..pass(TriageOutcome.skipped, undo: undo('3'), still: (_) => true);
    expect(await s.back(), isFalse);
    expect((s.current, s.canUndo), (null, true), reason: 'an Annulla that failed can be tried again');
    works = true;
    expect(await s.back(), isTrue);
    expect(s.current!.message.id, '3');
    expect(undone, ['3']);
    expect(await s.back(), isTrue);
    expect(s.current!.message.id, '1');
    expect(undone, ['3', '1']);
    expect(await s.back(), isFalse);
    expect(s.counts, isEmpty);
  });

  group('the Regole (#447)', () {
    final archive = TriageRule('a', RuleContent(from: 'x@y.it', archive: true));
    final star = TriageRule('a', RuleContent(from: 'x@y.it', star: true));
    void pass(TriageSession s, List<TriageRule> rules, {bool works = true}) =>
        s.pass(TriageOutcome.archived, undo: () async => works, still: (_) => true, rules: rules);

    test('the second same Azione repeats, not in a row too; another one does not', () {
      final s = session(['1', '2', '3', '4']);
      pass(s, [archive]);
      expect(s.repeated, isEmpty);
      pass(s, [star]);
      expect(s.repeated, isEmpty);
      pass(s, [archive, star]);
      expect(s.repeated, [archive, star]);
      pass(s, const []);
      expect(s.repeated, isEmpty);
    });

    test('an Azione taken back does not count', () async {
      final s = session(['1', '2', '3']);
      pass(s, [archive]);
      await s.back();
      pass(s, [archive]);
      expect(s.repeated, isEmpty);
      pass(s, [archive]);
      expect(s.repeated, [archive]);
    });

    test('a Regola takes its cards wherever they are, and Annulla brings them back in one step', () async {
      final s = session(['1', '2', '3', '4', '5']);
      Set<(String, String)> keys(List<String> ids) => {for (final id in ids) ('a', 't-$id')};
      pass(s, const []);
      expect(_ids(s.left), ['2', '3', '4', '5']);
      s
        ..created.add(archive)
        // The first was gone through: not taken again.
        ..sweep(keys(['1', '2', '3', '5']), TriageOutcome.archived, undo: _nothing, still: (_) => true);
      expect((s.current!.message.id, s.behind, '${_ids(s.left)}'), ('4', 0, '[4]'));
      expect(s.counts, {TriageOutcome.archived: 4});
      expect(s.repeated, isEmpty);
      pass(s, const []);
      expect(s.current, isNull);
      await s.back();
      expect(await s.back(), isTrue);
      expect((s.current!.message.id, s.behind, '${_ids(s.left)}'), ('2', 3, '[2, 3, 4, 5]'));
      expect(s.created, {archive}, reason: 'it stays on the Provider');
      await s.back();
      expect(s.canUndo, isFalse);
    });

    test('a Regola that takes only cards behind leaves the one in front', () {
      final s = session(['1', '2', '3'])..sweep({('a', 't-3')}, TriageOutcome.read, undo: _nothing, still: (_) => true);
      expect((s.current!.message.id, s.behind, s.canUndo), ('1', 1, true));
      s.sweep({('b', 't-1')}, TriageOutcome.read, undo: _nothing, still: (_) => true);
      expect(s.counts, {TriageOutcome.read: 1});
    });
  });
}
