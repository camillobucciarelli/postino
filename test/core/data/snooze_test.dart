// Posticipa (#443) on the seam of the fake Provider: the real database, sync engine, queue and voci under it.
import 'package:flutter_test/flutter_test.dart';
import 'package:postino/core/data/postino_database.dart';
import 'package:postino/core/data/snooze_store.dart';
import 'package:postino/core/data/sync_engine.dart';
import 'package:postino/core/domain/inbox_repository.dart';
import 'package:postino/core/domain/mail_action.dart';
import 'package:postino/core/domain/mail_provider.dart';
import 'package:postino/core/domain/message.dart';
import 'package:postino/core/domain/notification_action.dart';
import 'package:postino/core/domain/notification_action_use_case.dart';
import 'package:postino/core/domain/snoozed.dart';
import 'package:postino/main.dart';

import '../../support/fake_mail_provider.dart';
import '../../support/harness.dart';

void main() {
  late Harness h;
  late FakeMailProvider a;
  late SyncEngine engine;
  late DateTime until;

  Future<List<InboxEntry>> view(String label) => getIt<InboxRepository>().watchMessages('a', label).first;
  Future<List<String>> ids(String label) async => [for (final e in await view(label)) e.message.id];
  Future<Map<String, Snoozed>> momenti() => SnoozeStore(getIt<PostinoDatabase>()).of('a');
  Placement placement(Message m) => valueOf(m, placementAttribute) as Placement;

  setUp(() async {
    h = await Harness.create();
    a = (await h.addAccount('a'))
      ..deliver(msg('old', isRead: true, date: DateTime.utc(2026)))
      ..deliver(msg('new', isRead: true, date: DateTime.utc(2026, 2)));
    engine = getIt<SyncEngine>();
    await engine.syncAll();
    until = h.clock.now().add(const Duration(hours: 20));
  });

  test('offline: out of the posta in arrivo, in Posticipati with its momento, then on the Provider', () async {
    a.goOffline();
    await engine.act('a', ['old'], Snooze(until));
    expect(await ids(inboxLabelId), ['new']);
    expect((await view(snoozedLabelId)).single.snoozed, Snoozed(until: until));

    a.goOnline();
    await engine.syncAll();
    expect(placement(a.message('old')), Placement.snoozed);
  });

  test('back once at its momento: da leggere, on top, with its sign and a notification', () async {
    await engine.act('a', ['old'], Snooze(until));
    h.clock.advance(const Duration(hours: 19));
    await engine.syncAll();
    expect(await ids(inboxLabelId), ['new'], reason: 'not before its momento');

    h.clock.advance(const Duration(hours: 1));
    await engine.syncAll();
    final top = (await view(inboxLabelId)).first;
    expect((top.message.id, top.unread), ('old', true));
    expect(top.snoozed, Snoozed(until: until, returnedAt: h.clock.now()));
    expect(await ids(snoozedLabelId), isEmpty);
    expect([for (final n in h.notifications.shown) n.messageId], ['old']);
    expect(placement(a.message('old')), Placement.inbox);
    expect(a.message('old').isRead, isFalse);

    await engine.syncAll();
    expect(h.notifications.shown, hasLength(1), reason: 'once');
  });

  test('due while offline: back here at the next poll, on the Provider once online', () async {
    await engine.act('a', ['old'], Snooze(until));
    a.goOffline();
    h.clock.advance(const Duration(days: 2));
    await engine.syncAll();
    expect(await ids(inboxLabelId), ['old', 'new']);
    a.goOnline();
    await engine.syncAll();
    expect(placement(a.message('old')), Placement.inbox);
    expect(h.notifications.shown, hasLength(1));
  });

  test('a reply brings it back at once and its momento goes', () async {
    await engine.act('a', ['old'], Snooze(until));
    a.deliver(msg('reply', conversationId: 't-old', date: DateTime.utc(2026, 3)));
    await engine.syncAll();
    expect((await view(inboxLabelId)).first.count, 2);
    expect(await ids(snoozedLabelId), isEmpty);
    expect(await momenti(), isEmpty);
    expect(placement(a.message('old')), Placement.inbox);
    expect([for (final n in h.notifications.shown) n.messageId], ['reply']);
  });

  test('taken out of Posticipati elsewhere before its momento: the momento goes, no notification', () async {
    await engine.act('a', ['old'], Snooze(until));
    a.deliver(copyOf(a.message('old'), labelIds: const [inboxLabelId]));
    await engine.syncAll();
    expect(await momenti(), isEmpty);
    h.clock.advance(const Duration(days: 2));
    await engine.syncAll();
    expect(h.notifications.shown, isEmpty);
    expect(a.message('old').isRead, isTrue);
  });

  test('brought back by another device: this one notifies too, and moves nothing', () async {
    await engine.act('a', ['old'], Snooze(until));
    h.clock.advance(const Duration(days: 1));
    a.deliver(copyOf(a.message('old'), labelIds: const [inboxLabelId], isRead: false));
    final calls = a.actionCalls.length;
    await engine.syncAll();
    expect([for (final n in h.notifications.shown) n.messageId], ['old']);
    expect(a.actionCalls, hasLength(calls));
  });

  test('a momento that came before the move waits for it', () async {
    final db = getIt<PostinoDatabase>();
    await SnoozeStore(db).set('a', 't-old', Snoozed(until: until), at: h.clock.now());
    h.clock.advance(const Duration(days: 1));
    await engine.syncAll();
    expect(h.notifications.shown, isEmpty);
    a.deliver(copyOf(a.message('old'), labelIds: const [snoozedLabelId]));
    await engine.syncAll();
    expect((await ids(inboxLabelId)).first, 'old');
    expect(h.notifications.shown, hasLength(1));
  });

  group('Annulla', () {
    const hold = Duration(seconds: 8);

    test('of Posticipa: as it was, with no momento', () async {
      await engine.act('a', ['old'], Snooze(until), hold: hold);
      expect(await engine.cancelAction('a', ['old'], Snooze(until)), isTrue);
      expect(await ids(inboxLabelId), ['new', 'old']);
      expect(await momenti(), isEmpty);
      expect(a.actionCalls, isEmpty);
    });

    test('of a new momento for what waits already: the one before', () async {
      await engine.act('a', ['old'], Snooze(until));
      final later = Snooze(until.add(const Duration(days: 3)));
      await engine.act('a', ['old'], later, hold: hold);
      expect((await momenti())['t-old']!.until, later.until);
      expect(await engine.cancelAction('a', ['old'], later), isTrue);
      expect((await momenti())['t-old']!.until, until);
      expect(await ids(snoozedLabelId), ['old']);
    });

    test('of Elimina from Posticipati: waits again, for the same momento', () async {
      await engine.act('a', ['old'], Snooze(until));
      await engine.act('a', ['old'], const Delete(), hold: hold);
      expect(await momenti(), isEmpty);
      expect(await engine.cancelAction('a', ['old'], const Delete()), isTrue);
      expect((await momenti())['t-old']!.until, until);
      expect(await ids(snoozedLabelId), ['old']);
    });
  });

  test('Ripristina from Posticipati: in the posta in arrivo, the momento goes', () async {
    await engine.act('a', ['old'], Snooze(until));
    await engine.act('a', ['old'], const Restore());
    expect(await ids(inboxLabelId), ['new', 'old']);
    expect(await momenti(), isEmpty);
  });

  test('a reply in Inviati stays where it is', () async {
    a.deliver(msg('sent', conversationId: 't-old', isRead: true, labelIds: const [sentLabelId]));
    await engine.syncAll();
    await engine.act('a', ['old', 'sent'], Snooze(until));
    expect(a.message('sent').labelIds, [sentLabelId]);
  });

  test("Posticipa of a notification: the whole Conversazione, to tomorrow's morning", () async {
    a.deliver(msg('unread', conversationId: 't-old'));
    await engine.syncAll();
    await getIt<NotificationActionUseCase>().run((
      conversation: (accountId: 'a', conversationId: 't-old'),
      action: NotificationAction.snooze,
    ));
    expect(await ids(inboxLabelId), ['new']);
    final now = h.clock.now().toLocal();
    expect((await momenti())['t-old']!.until, DateTime(now.year, now.month, now.day + 1, 8).toUtc());
  });

  test("the Provider's id of Posticipati is ours here, from the pages of the initial sync too", () async {
    final dao = getIt<PostinoDatabase>().messagesDao;
    await dao.applySync(
      'a',
      SyncBatch(
        cursor: '',
        messages: [
          msg('p', labelIds: const ['Label_9']),
        ],
      ),
      saveCursor: false,
    );
    await dao.applySync(
      'a',
      SyncBatch(
        cursor: 'c',
        messages: [
          msg('q', labelIds: const ['Label_9']),
        ],
        labels: const [Label(id: 'Label_9', name: 'posticipati', kind: LabelKind.etichetta)],
      ),
    );
    expect(await ids(snoozedLabelId), unorderedEquals(['p', 'q']));
    expect(await getIt<InboxRepository>().watchLabels('a').first, isEmpty, reason: 'a place, not an Etichetta');
    expect(await getIt<InboxRepository>().watchAllLabels().first, isEmpty);
  });
}
