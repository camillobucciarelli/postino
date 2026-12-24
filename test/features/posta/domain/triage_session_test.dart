// The Sessione di smistamento (#442): which cards, in which order, going on and back.
import 'package:flutter_test/flutter_test.dart';
import 'package:postino/core/domain/account.dart';
import 'package:postino/core/domain/inbox_repository.dart';
import 'package:postino/features/posta/domain/triage_passed.dart';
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
}
