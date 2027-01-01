// Posticipa (#443) on the seam of the fake Provider: the real database, sync engine, queue and voci under it.
import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:postino/core/data/background_notification_action.dart';
import 'package:postino/core/data/imap/imap_threads.dart';
import 'package:postino/core/data/mail_store.dart';
import 'package:postino/core/data/postino_database.dart';
import 'package:postino/core/data/snooze_store.dart';
import 'package:postino/core/data/snoozed_json.dart';
import 'package:postino/core/data/sync/new_mail_notifier.dart';
import 'package:postino/core/data/sync/notification_cleanup.dart';
import 'package:postino/core/data/sync/pending_returns.dart';
import 'package:postino/core/data/sync/snooze_return.dart';
import 'package:postino/core/data/sync_engine.dart';
import 'package:postino/core/domain/account.dart';
import 'package:postino/core/domain/inbox_repository.dart';
import 'package:postino/core/domain/mail_action.dart';
import 'package:postino/core/domain/mail_provider.dart';
import 'package:postino/core/domain/message.dart';
import 'package:postino/core/domain/notification_action.dart';
import 'package:postino/core/domain/notification_action_use_case.dart';
import 'package:postino/core/domain/outbox_repository.dart';
import 'package:postino/core/domain/result.dart';
import 'package:postino/core/domain/settings_entry.dart';
import 'package:postino/core/domain/settings_repository.dart';
import 'package:postino/core/domain/snoozed.dart';
import 'package:postino/main.dart';

import '../../support/fake_mail_provider.dart';
import '../../support/fake_settings_sync_control.dart';
import '../../support/harness.dart';

void main() {
  late Harness h;
  late FakeMailProvider a;
  late SyncEngine engine;
  late DateTime until;

  Future<List<InboxEntry>> view(String label) => getIt<InboxRepository>().watchMessages('a', label).first;
  Future<List<String>> ids(String label) async => [for (final e in await view(label)) e.message.id];
  Future<Map<String, Snoozed>> momenti() => SnoozeStore(getIt<PostinoDatabase>()).of('a');
  Future<List<PostinoSettingRow>> rows() =>
      getIt<PostinoDatabase>().postinoSettingsDao.readPrefixWithTombstones(snoozeKey('a', ''));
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
    expect(top.snoozed, Snoozed(until: until, returnedAt: h.clock.now(), moved: true));
    expect(await ids(snoozedLabelId), isEmpty);
    expect([for (final n in h.notifications.shown) n.messageId], ['ritorno:t-old']);
    expect(placement(a.message('old')), Placement.inbox);
    expect(a.message('old').isRead, isFalse);

    await engine.syncAll();
    expect(h.notifications.shown, hasLength(1), reason: 'once');
  });

  test('the sign goes a week after the return', () async {
    await engine.act('a', ['old'], Snooze(until));
    h.clock.advance(const Duration(hours: 20));
    await engine.syncAll();
    h.clock.advance(const Duration(days: 6));
    await engine.syncAll();
    expect((await view(inboxLabelId)).first.snoozed, isNotNull);
    h.clock.advance(const Duration(days: 2));
    await engine.syncAll();
    expect(await momenti(), isEmpty);
    expect((await view(inboxLabelId)).map((e) => e.snoozed), everyElement(isNull));
  });

  test('its notification goes when it is deleted elsewhere, its sign gone already', () async {
    await engine.act('a', ['old'], Snooze(until));
    h.clock.advance(const Duration(days: 1));
    await engine.syncAll();
    h.clock.advance(const Duration(days: 8));
    await engine.syncAll();
    expect(await momenti(), isEmpty);
    expect(h.notifications.visibleMessages, ['ritorno:t-old']);
    a.removeRemotely('old');
    await engine.syncAll();
    expect(h.notifications.visibleMessages, isEmpty);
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

  test('a reply already here, downloaded by opening the Conversazione, brings it back too', () async {
    await engine.act('a', ['old'], Snooze(until));
    a.deliver(msg('reply', conversationId: 't-old', date: DateTime.utc(2026, 3)));
    await engine.openConversation('a', 't-old');
    expect(await ids(inboxLabelId), ['reply', 'new']);
    expect((await view(inboxLabelId)).first.count, 2, reason: 'at once, with what waited');
    expect(await ids(snoozedLabelId), isEmpty);
    expect(await momenti(), isEmpty);
    expect(placement(a.message('old')), Placement.inbox);
  });

  test('a reply found by a sync redone from scratch brings it back too', () async {
    await engine.act('a', ['old'], Snooze(until));
    a
      ..deliver(msg('reply', conversationId: 't-old', date: DateTime.utc(2026, 3)))
      ..expireCursors();
    await engine.syncAll();
    expect(await ids(snoozedLabelId), isEmpty);
    expect(await momenti(), isEmpty);
    expect(placement(a.message('old')), Placement.inbox);
  });

  test('a sync redone from scratch leaves what waits where it is, its older messages in arrivo too', () async {
    a.deliver(msg('older', conversationId: 't-old', isRead: true, date: DateTime.utc(2025)));
    await engine.syncAll();
    await engine.act('a', ['old'], Snooze(until));
    a.expireCursors();
    await engine.syncAll();
    expect(await ids(snoozedLabelId), ['old']);
    expect(await momenti(), hasLength(1));
  });

  test('its notification goes once the posta in arrivo of the Account no longer notifies', () async {
    await engine.act('a', ['old'], Snooze(until));
    h.clock.advance(const Duration(days: 1));
    await engine.syncAll();
    expect(h.notifications.visibleMessages, ['ritorno:t-old']);
    await getIt<SettingsRepository>().setNotificationLabel('a', inboxLabelId, enabled: false);
    await engine.syncAll();
    expect(h.notifications.visibleMessages, isEmpty);
  });

  test('what waits is organized by the user: the Etichettatura automatica leaves it alone', () async {
    await engine.act('a', ['old'], Snooze(until));
    final dao = getIt<PostinoDatabase>().intentsDao;
    expect(await dao.hasUserLabel('a', 'old'), isTrue);
    expect(await dao.hasUserLabel('a', 'new'), isFalse);
  });

  test('said to be back by a device that stopped midway: this one finishes it, after a while', () async {
    await engine.act('a', ['old'], Snooze(until));
    h.clock.advance(const Duration(days: 1));
    await SnoozeStore(getIt<PostinoDatabase>()).set(
      'a',
      't-old',
      Snoozed(until: until, returnedAt: h.clock.now()),
      at: h.clock.now(),
    );
    await engine.syncAll();
    expect(await ids(snoozedLabelId), ['old'], reason: 'that device may still be moving it');
    h.clock.advance(const Duration(minutes: 11));
    await engine.syncAll();
    expect(placement(a.message('old')), Placement.inbox);
    expect(a.message('old').isRead, isFalse);
    expect(h.notifications.shown, hasLength(1));
  });

  test('back, then put in Posticipati again elsewhere: stays there, with no momento', () async {
    await engine.act('a', ['old'], Snooze(until));
    h.clock.advance(const Duration(days: 1));
    await engine.syncAll();
    a.deliver(copyOf(a.message('old'), labelIds: const [snoozedLabelId]));
    a.expireCursors();
    await engine.syncAll();
    expect(await ids(snoozedLabelId), ['old']);
    final back = (await rows()).single.updatedAt;
    h.clock.advance(const Duration(hours: 1));
    await engine.syncAll();
    expect(await momenti(), isEmpty);
    expect((await rows()).single.updatedAt, back + 1, reason: 'a momento chosen since on another device wins');
    h.clock.advance(const Duration(hours: 1));
    await engine.syncAll();
    expect(await ids(snoozedLabelId), ['old']);
    expect(h.notifications.shown, hasLength(1));
  });

  test('first seen here after a return stopped midway: finished, not taken for put back by the user', () async {
    final now = h.clock.now();
    await SnoozeStore(getIt<PostinoDatabase>()).set(
      'a',
      't-late',
      Snoozed(until: now, returnedAt: now),
      at: now,
    );
    h.clock.advance(const Duration(minutes: 11));
    a.deliver(msg('late', isRead: true, labelIds: const [snoozedLabelId]));
    await engine.syncAll();
    expect(placement(a.message('late')), Placement.inbox);
    expect(h.notifications.visibleMessages, ['ritorno:t-late']);
  });

  test('a batch that left messages for later says nothing of the returns', () async {
    await engine.act('a', ['old'], Snooze(until));
    final back = h.clock.now();
    final concluded = Snoozed(until: until, returnedAt: back, moved: true);
    final open = Snoozed(until: until, returnedAt: back);
    final store = SnoozeStore(getIt<PostinoDatabase>());
    await store.set('a', 't-old', concluded, at: back);
    await store.set('a', 't-new', open, at: back);
    h.clock.advance(const Duration(minutes: 11));
    a.deferredIds = ['old', 'reply'];
    await engine.syncAll();
    expect(await momenti(), {'t-old': concluded, 't-new': open});

    // The next poll, before their retry is due.
    a
      ..deferredIds = []
      ..awaitingRetry = true;
    await engine.syncAll();
    expect(await momenti(), {'t-old': concluded, 't-new': open});

    a.awaitingRetry = false;
    await engine.syncAll();
    expect(await momenti(), {'t-new': Snoozed(until: until, returnedAt: back, moved: true)});
  });

  test('what is written after a return never replaces a momento chosen meanwhile', () async {
    final store = SnoozeStore(getIt<PostinoDatabase>());
    final read = Snoozed(until: until, returnedAt: h.clock.now(), moved: true);
    final chosen = Snoozed(until: until.add(const Duration(days: 1)));
    await store.set('a', 't-old', chosen, at: h.clock.now());
    await store.dropReturned('a', 't-old', read);
    await store.concluded('a', 't-old', read);
    expect(await momenti(), {'t-old': chosen});
  });

  test('a return the Provider refuses is tried, and notified, once', () async {
    await engine.act('a', ['old'], Snooze(until));
    a.placementFailure = const RejectedFailure('OVERQUOTA');
    h.clock.advance(const Duration(days: 1));
    for (var i = 0; i < 4; i++) {
      await engine.syncAll();
      h.clock.advance(const Duration(minutes: 11));
    }
    expect(await ids(snoozedLabelId), ['old']);
    expect(h.notifications.shown, hasLength(1));
    expect(a.actionCalls.where((c) => c.$2 is Restore), hasLength(1));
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
    await SnoozeStore(getIt<PostinoDatabase>()).set(
      'a',
      't-old',
      Snoozed(until: until, returnedAt: h.clock.now()),
      at: h.clock.now(),
    );
    final calls = a.actionCalls.length;
    await engine.syncAll();
    expect([for (final n in h.notifications.shown) n.messageId], ['ritorno:t-old']);
    expect(a.actionCalls, hasLength(calls));
  });

  test('brought back by another device, its going from Posticipati not read yet (#427): no reply, and it notifies once '
      'it is', () async {
    await engine.act('a', ['old'], Snooze(until));
    h.clock.advance(const Duration(days: 1));
    final back = Snoozed(until: until, returnedAt: h.clock.now());
    await SnoozeStore(getIt<PostinoDatabase>()).set('a', 't-old', back, at: h.clock.now());
    a
      ..deliver(msg('moved', conversationId: 't-old', messageId: a.message('old').messageId))
      ..awaitingRetry = true;
    await engine.syncAll();
    expect(await momenti(), {'t-old': back});
    expect([for (final n in h.notifications.shown) n.messageId], isNot(contains('ritorno:t-old')));

    a
      ..removeRemotely('old')
      ..awaitingRetry = false;
    await engine.syncAll();
    expect([for (final n in h.notifications.shown) n.messageId], contains('ritorno:t-old'));
  });

  test('a reply brings it back also when neither has a Message-ID', () async {
    a.deliver(msg('bare', messageId: '', isRead: true));
    await engine.syncAll();
    await engine.act('a', ['bare'], Snooze(until));
    a.deliver(msg('reply', conversationId: 't-bare', messageId: '', date: DateTime.utc(2026, 3)));
    await engine.syncAll();
    expect(await ids(snoozedLabelId), isEmpty);
    expect(await momenti(), isEmpty);
  });

  for (final (own, what) in [
    (null, 'there'),
    ('waiting', 'nowhere, it has one'),
    ('returned', 'there, its own is over'),
  ]) {
    test('known later to be of another Conversazione (#427): its momento goes $what', () async {
      await engine.act('a', ['old'], Snooze(until));
      final other = switch (own) {
        null => null,
        'waiting' => Snoozed(until: until.add(const Duration(days: 1))),
        _ => Snoozed(until: h.clock.now(), returnedAt: h.clock.now(), moved: true),
      };
      if (other != null) await getIt<MailStore>().snoozes.set('a', 't-new', other, at: h.clock.now());
      a.deliver(withConversation(a.message('old'), 't-new'));
      await engine.syncAll();
      expect(await momenti(), {'t-new': own == 'waiting' ? other : Snoozed(until: until)});
      expect(await ids(snoozedLabelId), hasLength(1));
      expect(placement(a.message('old')), Placement.snoozed);
    });
  }

  test('due and moved elsewhere, not said to be back: no notification, the momento stays', () async {
    await engine.act('a', ['old'], Snooze(until));
    h.clock.advance(const Duration(days: 1));
    a.deliver(copyOf(a.message('old'), labelIds: const [], isRead: false));
    await engine.syncAll();
    expect(h.notifications.shown, isEmpty);
    expect(await momenti(), hasLength(1));
  });

  test('no longer stored here is not moved elsewhere: the momento stays', () async {
    await engine.act('a', ['old'], Snooze(until));
    a.removeRemotely('old');
    await engine.syncAll();
    expect((await momenti())['t-old'], Snoozed(until: until));
  });

  test('posticipata and due both offline: da leggere once online, with its notification', () async {
    a.goOffline();
    await engine.act('a', ['old'], Snooze(until));
    h.clock.advance(const Duration(days: 1));
    await engine.syncAll();
    a.goOnline();
    await engine.syncAll();
    await engine.syncAll();
    expect(a.message('old').isRead, isFalse);
    expect((await view(inboxLabelId)).first.unread, isTrue);
    expect(h.notifications.visibleMessages, ['ritorno:t-old']);
  });

  test('a return whose answer was lost is still ours: da leggere', () async {
    await engine.act('a', ['old'], Snooze(until));
    h.clock.advance(const Duration(days: 1));
    a.loseAnswer = true;
    await engine.syncAll();
    expect(placement(a.message('old')), Placement.inbox);
    expect(a.message('old').isRead, isTrue, reason: 'the replay stopped there');
    await engine.syncAll();
    expect(a.message('old').isRead, isFalse);
    expect(h.notifications.visibleMessages, ['ritorno:t-old']);
  });

  test('brought back offline, but back and read elsewhere first: stays read, no Conflitto', () async {
    await engine.act('a', ['old'], Snooze(until));
    a.goOffline();
    h.connectivity.online = false;
    h.clock.advance(const Duration(days: 1));
    await engine.syncAll();
    h.connectivity.online = true;
    a
      ..goOnline()
      ..deliver(copyOf(a.message('old'), labelIds: const [inboxLabelId], isRead: true));
    await engine.syncAll();
    expect(a.message('old').isRead, isTrue);
    expect((await view(inboxLabelId)).firstWhere((e) => e.message.id == 'old').unread, isFalse);
    expect(await getIt<PostinoDatabase>().select(getIt<PostinoDatabase>().conflicts).get(), isEmpty);
    expect(await getIt<PostinoDatabase>().select(getIt<PostinoDatabase>().intents).get(), isEmpty);
    expect(h.notifications.visibleMessages, isEmpty);
  });

  test('brought back offline, but archived elsewhere first: the Provider wins, no Conflitto', () async {
    a.deliver(msg('old2', conversationId: 't-old', isRead: true, date: DateTime.utc(2026, 1, 2)));
    await engine.syncAll();
    await engine.act('a', ['old', 'old2'], Snooze(until));
    a.goOffline();
    h.connectivity.online = false;
    h.clock.advance(const Duration(days: 1));
    await engine.syncAll();
    h.connectivity.online = true;
    a
      ..goOnline()
      ..deliver(copyOf(a.message('old'), labelIds: const []))
      ..deliver(copyOf(a.message('old2'), labelIds: const []));
    await engine.syncAll();
    for (final id in ['old', 'old2']) {
      expect(placement(a.message(id)), Placement.archive);
      expect(a.message(id).isRead, isTrue);
    }
    expect(await ids(inboxLabelId), ['new']);
    expect(h.notifications.visibleMessages, isEmpty);
    expect(await getIt<PostinoDatabase>().select(getIt<PostinoDatabase>().conflicts).get(), isEmpty);
  });

  test('its notification outlives a new id of the message (IMAP), and goes once it is read', () async {
    await engine.act('a', ['old'], Snooze(until));
    h.clock.advance(const Duration(days: 1));
    await engine.syncAll();
    a
      ..removeRemotely('old')
      ..deliver(msg('moved', conversationId: 't-old'));
    await engine.syncAll();
    expect(h.notifications.visibleMessages, contains('ritorno:t-old'));
    await engine.act('a', ['moved'], const MarkRead());
    await engine.syncAll();
    expect(h.notifications.visibleMessages, isEmpty);
  });

  test('due here, but put off again on another device: waits for the new momento', () async {
    await engine.act('a', ['old'], Snooze(until));
    final later = until.add(const Duration(days: 3));
    h.clock.advance(const Duration(days: 1));
    final store = getIt<MailStore>();
    final settings = FakeSettingsSyncControl(
      onSync: () => store.snoozes.set('a', 't-old', Snoozed(until: later), at: h.clock.now()),
    );
    final back = SnoozeReturn(store, getIt<NewMailNotifier>(), h.clock, settings);
    final account = (await store.accounts()).single;
    await back.refresh('a');
    expect(await back.due(account), isFalse);
    expect(settings.cycles, 1);
    expect(await ids(snoozedLabelId), ['old']);
    h.clock.advance(const Duration(days: 1));
    await back.refresh('a');
    expect(await back.due(account), isFalse);
    expect(settings.cycles, 1, reason: 'nothing due: the Impostazioni are not asked');
  });

  // What the other device chose before this one was online again comes with the Impostazioni.
  for (final (what, chosen) in [('put off again', true), ('its momento taken away', false)]) {
    test('brought back offline, but $what on another device before: stays in Posticipati', () async {
      await engine.act('a', ['old'], Snooze(until));
      h.clock.advance(const Duration(hours: 1));
      final elsewhere = h.clock.now();
      a.goOffline();
      h.clock.advance(const Duration(days: 1));
      await engine.syncAll();
      expect(await ids(inboxLabelId), ['old', 'new']);
      expect(h.notifications.visibleMessages, ['ritorno:t-old']);

      final later = Snoozed(until: until.add(const Duration(days: 3)));
      await getIt<PostinoDatabase>().postinoSettingsDao.applyRemote([
        SettingsEntry(
          key: snoozeKey('a', 't-old'),
          value: chosen ? encodeSnoozed(later) : null,
          updatedAt: elsewhere.millisecondsSinceEpoch,
          deviceId: 'altro',
          deleted: !chosen,
        ),
      ]);
      a.goOnline();
      await engine.syncAll();
      expect(placement(a.message('old')), Placement.snoozed);
      expect(a.message('old').isRead, isTrue);
      expect(await ids(snoozedLabelId), ['old']);
      expect((await view(snoozedLabelId)).single.unread, isFalse);
      expect(h.notifications.visibleMessages, isEmpty);
      expect(await momenti(), chosen ? {'t-old': later} : isEmpty);
      if (!chosen) return;
      h.clock.advance(const Duration(days: 3));
      await engine.syncAll();
      expect(placement(a.message('old')), Placement.inbox);
      expect(h.notifications.visibleMessages, ['ritorno:t-old']);
    });
  }

  test('brought back offline, then archived here: a momento of another device does not undo the archive', () async {
    await engine.act('a', ['old'], Snooze(until));
    a.goOffline();
    h.clock.advance(const Duration(days: 1));
    await engine.syncAll();
    await engine.act('a', ['old'], const Archive());
    a.goOnline();
    await engine.syncAll();
    expect(placement(a.message('old')), Placement.archive);
    expect(await getIt<PostinoDatabase>().select(getIt<PostinoDatabase>().intents).get(), isEmpty);
  });

  test('brought back offline, and offline for more than a week: still back, da leggere', () async {
    await engine.act('a', ['old'], Snooze(until));
    a.goOffline();
    for (final days in [1, 8, 1]) {
      h.clock.advance(Duration(days: days));
      await engine.syncAll();
    }
    expect(await ids(inboxLabelId), ['old', 'new']);
    a.goOnline();
    await engine.syncAll();
    expect(placement(a.message('old')), Placement.inbox);
    expect(a.message('old').isRead, isFalse);
  });

  test('brought back online, its replay stopped, then put off again on another device: stays in Posticipati', () async {
    final store = getIt<MailStore>();
    await engine.act('a', ['old'], Snooze(until));
    h.clock.advance(const Duration(days: 1));
    final back = SnoozeReturn(store, getIt<NewMailNotifier>(), h.clock, FakeSettingsSyncControl());
    expect(await back.due((await store.accounts()).single), isTrue);
    h.clock.advance(const Duration(hours: 1));
    final later = Snoozed(until: until.add(const Duration(days: 3)));
    await getIt<PostinoDatabase>().postinoSettingsDao.applyRemote([
      SettingsEntry(
        key: snoozeKey('a', 't-old'),
        value: encodeSnoozed(later),
        updatedAt: h.clock.now().millisecondsSinceEpoch,
        deviceId: 'altro',
      ),
    ]);
    await engine.syncAll();
    expect(placement(a.message('old')), Placement.snoozed);
    expect(await momenti(), {'t-old': later});
  });

  test('brought back offline, then archived and put back by the user: in the posta in arrivo', () async {
    await engine.act('a', ['old'], Snooze(until));
    a.goOffline();
    h.clock.advance(const Duration(days: 1));
    await engine.syncAll();
    await engine.act('a', ['old'], const Archive(), replay: false);
    await engine.act('a', ['old'], const Restore(archivedToo: true), replay: false);
    a.goOnline();
    await engine.syncAll();
    expect(placement(a.message('old')), Placement.inbox);
    expect((await ids(inboxLabelId)).toSet(), {'old', 'new'});
  });

  test('brought back offline, archived and Annulla: a later momento of another device still wins', () async {
    const hold = Duration(seconds: 5);
    await engine.act('a', ['old'], Snooze(until));
    a.goOffline();
    h.clock.advance(const Duration(days: 1));
    await engine.syncAll();
    await engine.act('a', ['old'], const Archive(), hold: hold);
    expect(await engine.cancelAction('a', ['old'], const Archive()), isTrue);
    h.clock.advance(const Duration(hours: 1));
    final later = Snoozed(until: until.add(const Duration(days: 3)));
    await getIt<PostinoDatabase>().postinoSettingsDao.applyRemote([
      SettingsEntry(
        key: snoozeKey('a', 't-old'),
        value: encodeSnoozed(later),
        updatedAt: h.clock.now().millisecondsSinceEpoch,
        deviceId: 'altro',
      ),
    ]);
    a.goOnline();
    await engine.syncAll();
    expect(placement(a.message('old')), Placement.snoozed);
    expect(await momenti(), {'t-old': later});
  });

  test('the Impostazioni are read before an offline return is replayed, and only then', () async {
    final store = getIt<MailStore>();
    final account = (await store.accounts()).single;
    final settings = FakeSettingsSyncControl();
    final back = SnoozeReturn(store, getIt<NewMailNotifier>(), h.clock, settings);
    final returns = PendingReturns(store, getIt<NotificationCleanup>(), share: back.share);
    await engine.act('a', ['old'], Snooze(until));
    await returns.check('a');
    expect(settings.cycles, 0);
    h.clock.advance(const Duration(days: 1));
    a.goOffline();
    await back.due(account, offline: true);
    await returns.check('a');
    expect(settings.cycles, 1);
    expect(await ids(inboxLabelId), ['old', 'new'], reason: 'no other momento: it stays back');
    a.goOnline();
    await engine.syncAll();
    await returns.check('a');
    expect(settings.cycles, 1, reason: 'on the Provider: nothing left to check');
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
    await getIt<NotificationActionUseCase>().run(
      const NotificationActionTap(
        conversation: (accountId: 'a', conversationId: 't-old'),
        action: NotificationAction.snooze,
      ),
    );
    expect(await ids(inboxLabelId), ['new']);
    final now = h.clock.now().toLocal();
    expect((await momenti())['t-old']!.until, DateTime(now.year, now.month, now.day + 1, 8).toUtc());
  });

  for (final background in [false, true]) {
    const tap = NotificationActionTap(
      conversation: (accountId: 'a', conversationId: 't-old'),
      action: NotificationAction.snooze,
    );
    Future<void> run() async =>
        background ? runNotificationActionTask(tap) : getIt<NotificationActionUseCase>().run(tap);
    final where = background ? 'in a background engine' : 'in the app';

    test('Posticipa of a notification $where reaches the messages older than the sync window', () async {
      a.deliverOutsideWindow(msg('first', conversationId: 't-old', date: DateTime.utc(2020)));
      await run();
      expect(placement(a.message('old')), Placement.snoozed);
      expect(placement(a.message('first')), Placement.snoozed);
      expect(await ids(inboxLabelId), ['new']);
      expect(await momenti(), contains('t-old'));
    });

    test('Posticipa of a notification $where: a reply found with the older messages keeps it all here', () async {
      a
        ..deliverOutsideWindow(msg('first', conversationId: 't-old', date: DateTime.utc(2020)))
        ..deliver(msg('reply', conversationId: 't-old', date: DateTime.utc(2026, 3)), signal: false);
      const draft = OutgoingMessage(
        messageId: '<bozza@example.com>',
        from: 'a@example.com',
        to: ['b@example.com'],
        subject: 'Bozza',
        body: '<p>Ciao</p>',
      );
      if (background) await getIt<OutboxRepository>().saveDraft('a', draft, updatedAt: 0);
      await run();
      if (background) expect(a.draftCalls, isEmpty, reason: 'the Bozza stays with the app (#211)');
      expect(await ids(snoozedLabelId), isEmpty);
      expect(await momenti(), isEmpty);
      expect(placement(a.message('old')), Placement.inbox);
      expect(placement(a.message('first')), Placement.inbox);
    });
  }

  test('Posticipa of a notification: the older messages follow also when another download just brought them', () async {
    // The replay of the Posticipa waits behind this download in the Account's queue.
    a
      ..deliverOutsideWindow(msg('first', conversationId: 't-old', date: DateTime.utc(2020)))
      ..holdConversation = Completer();
    final download = engine.completeConversation('a', 't-old');
    final running = getIt<NotificationActionUseCase>().run(
      const NotificationActionTap(
        conversation: (accountId: 'a', conversationId: 't-old'),
        action: NotificationAction.snooze,
      ),
    );
    while (!(await momenti()).containsKey('t-old')) {
      await Future<void>.delayed(Duration.zero);
    }
    a.holdConversation!.complete();
    await download;
    await running;
    expect(placement(a.message('first')), Placement.snoozed);
  });

  test('Posticipa of a notification: a momento chosen while the older messages come stays', () async {
    a
      ..deliverOutsideWindow(msg('first', conversationId: 't-old', date: DateTime.utc(2020)))
      ..holdConversation = Completer();
    final running = getIt<NotificationActionUseCase>().run(
      const NotificationActionTap(
        conversation: (accountId: 'a', conversationId: 't-old'),
        action: NotificationAction.snooze,
      ),
    );
    while (!(await momenti()).containsKey('t-old')) {
      await Future<void>.delayed(Duration.zero);
    }
    final monday = until.add(const Duration(days: 3));
    await engine.act('a', ['old'], Snooze(monday), replay: false);
    a.holdConversation!.complete();
    await running;
    expect((await momenti())['t-old']!.until, monday);
  });

  test('Posticipa of a notification: the older messages follow also when the move changed the ids (IMAP)', () async {
    const conversation = (accountId: 'a', conversationId: 't-old');
    a.deliverOutsideWindow(msg('first', conversationId: 't-old', date: DateTime.utc(2020)));
    final useCase = getIt<NotificationActionUseCase>();
    final taken = await useCase.run(
      const NotificationActionTap(conversation: conversation, action: NotificationAction.snooze),
      replay: false,
    );
    await engine.replayActions('a');
    // What the Provider has after the move, brought by a sync that runs before the download.
    final moved = a.message('old');
    a
      ..removeRemotely('old', signal: false)
      ..deliver(
        msg('old-2', conversationId: 't-old', messageId: moved.messageId, date: moved.date, labelIds: moved.labelIds),
        signal: false,
      );
    final sync = engine.syncAll();
    await useCase.snoozeOlder(conversation, taken!);
    await sync;
    expect(placement(a.message('first')), Placement.snoozed);
    expect(await ids(inboxLabelId), ['new']);
  });

  test('one moved halfway by another device waits: a message already here is no reply', () async {
    a.deliver(msg('newer', conversationId: 't-old', date: DateTime.utc(2026, 3)));
    await engine.syncAll();
    await getIt<MailStore>().snoozes.set('a', 't-old', Snoozed(until: until), at: h.clock.now());
    a.changeElsewhere('old', placementAttribute, Placement.snoozed);
    await engine.syncAll();
    expect(await momenti(), contains('t-old'));
    expect(placement(a.message('old')), Placement.snoozed);
    a.changeElsewhere('newer', placementAttribute, Placement.snoozed);
    await engine.syncAll();
    expect((await momenti())['t-old']!.until, until);
  });

  test('Annulla of a new momento does not bring back the old one once a reply came', () async {
    await engine.act('a', ['old'], Snooze(until));
    final later = Snooze(until.add(const Duration(days: 3)));
    await engine.act('a', ['old'], later, hold: const Duration(seconds: 8));
    a.deliver(msg('reply', conversationId: 't-old', date: DateTime.utc(2026, 3)), signal: false);
    await engine.completeConversation('a', 't-old');
    expect(await momenti(), isEmpty);
    await engine.cancelAction('a', ['old'], later);
    expect(await momenti(), isEmpty);
    expect(await ids(snoozedLabelId), isEmpty);
  });

  test('an older message, downloaded by opening the Conversazione, is no reply', () async {
    await engine.act('a', ['old'], Snooze(until));
    a.deliverOutsideWindow(msg('first', conversationId: 't-old', date: DateTime.utc(2020)));
    await engine.openConversation('a', 't-old');
    expect(await ids(snoozedLabelId), ['old']);
    expect(await momenti(), contains('t-old'));
  });

  for (final (provider, snoozed) in [(ProviderKind.imap, false), (ProviderKind.gmail, true)]) {
    test('a lone message without Message-ID, from its notification, on ${provider.name}: snoozed $snoozed', () async {
      final b = await h.addAccount('b', provider: provider);
      await engine.syncAll();
      await getIt<SettingsRepository>().setNotificationActions((first: NotificationAction.snooze, second: null));
      b.deliver(msg('INBOX/1/9', conversationId: 'INBOX/1/9', messageId: ''));
      await engine.syncAll();
      expect(h.notifications.shown.last.actions, [if (snoozed) NotificationAction.snooze]);
      await getIt<NotificationActionUseCase>().run(
        const NotificationActionTap(
          conversation: (accountId: 'b', conversationId: 'INBOX/1/9'),
          action: NotificationAction.snooze,
        ),
      );
      final waits = await getIt<InboxRepository>().watchMessages('b', snoozedLabelId).first;
      expect(waits, hasLength(snoozed ? 1 : 0));
      expect(await getIt<MailStore>().snoozes.of('b'), hasLength(snoozed ? 1 : 0));
    });
  }

  test('on IMAP the notification of a reply to a message without Message-ID does not offer Posticipa', () async {
    final b = await h.addAccount('b', provider: ProviderKind.imap);
    await engine.syncAll();
    await getIt<SettingsRepository>().setNotificationActions((first: NotificationAction.snooze, second: null));
    b.deliver(msg('INBOX/1/9', conversationId: 'INBOX/1/9', messageId: ''));
    await engine.syncAll();
    b.deliver(msg('INBOX/1/10', conversationId: 'INBOX/1/9'));
    await engine.syncAll();
    expect(h.notifications.shown.last.messageId, 'INBOX/1/10');
    expect(h.notifications.shown.last.actions, isEmpty);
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
    final settled = await getIt<MailStore>().settledMessage('a', 'q');
    expect(settled!.labelIds, ['Label_9'], reason: 'the changes Gmail reports are on its own id');
    expect(await getIt<InboxRepository>().watchLabels('a').first, isEmpty, reason: 'a place, not an Etichetta');
    expect(await getIt<InboxRepository>().watchAllLabels().first, isEmpty);
  });
}
