// Pulizia delle notifiche (#238): on the seam of the fake Provider, with the real database and sync engine. A
// message's notification goes once it is no longer unread in the inbox, changed elsewhere or here.
import 'package:flutter_test/flutter_test.dart';
import 'package:postino/core/data/sync_engine.dart';
import 'package:postino/core/domain/inbox_repository.dart';
import 'package:postino/core/domain/mail_action.dart';
import 'package:postino/core/domain/message.dart';
import 'package:postino/core/domain/notification_action.dart';
import 'package:postino/core/domain/notification_action_use_case.dart';
import 'package:postino/core/domain/settings_repository.dart';
import 'package:postino/main.dart';

import '../../../support/fake_mail_provider.dart';
import '../../../support/harness.dart';

void main() {
  late Harness h;
  late FakeMailProvider a;
  late SyncEngine engine;

  Set<String> visible() => h.notifications.visibleConversations;

  setUp(() async {
    h = await Harness.create();
    a = (await h.addAccount('a'))..deliver(msg('0'));
    engine = getIt<SyncEngine>();
    await engine.syncAll();
    a
      ..deliver(msg('1'))
      ..deliver(msg('2'));
    await engine.syncAll();
    expect(visible(), {'t-1', 't-2'});
  });

  test('read elsewhere: at the next sync its notification goes, the other stays', () async {
    a.changeElsewhere('1', readAttribute, true);
    await engine.syncAll();
    expect(visible(), {'t-2'});
  });

  test('archived elsewhere: its notification goes', () async {
    a.changeElsewhere('1', placementAttribute, Placement.archive);
    await engine.syncAll();
    expect(visible(), {'t-2'});
  });

  test('deleted elsewhere (gone from the Provider): its notification goes', () async {
    a.removeRemotely('1');
    await engine.syncAll();
    expect(visible(), {'t-2'});
  });

  test('still unread in the inbox after a change (Stella): its notification stays', () async {
    a.changeElsewhere('1', starredAttribute, true);
    await engine.syncAll();
    expect(visible(), {'t-1', 't-2'});
  });

  test('read here, archived here, or opened here: its notification goes at once', () async {
    await engine.act('a', ['1'], const MarkRead());
    await pumpEventQueue();
    expect(visible(), {'t-2'});

    a.deliver(msg('3'));
    await engine.syncAll();
    await engine.act('a', ['3'], const Archive(), hold: const Duration(seconds: 5));
    await pumpEventQueue();
    expect(visible(), {'t-2'}, reason: 'a held Azione is applied here at once');

    await engine.openConversation('a', 't-2');
    expect(visible(), isEmpty);
  });

  test('two messages of one Conversazione, one read elsewhere: only its notification goes (#238)', () async {
    a
      ..deliver(msg('3', conversationId: 't-3'))
      ..deliver(msg('4', conversationId: 't-3'));
    await engine.syncAll();
    expect(h.notifications.visibleMessages, {'1', '2', '3', '4'});

    a.changeElsewhere('3', readAttribute, true);
    await engine.syncAll();
    expect(h.notifications.visibleMessages, {'1', '2', '4'}, reason: 'the Conversazione is still unread, 4 too');

    await engine.act('a', ['4'], const MarkRead());
    await pumpEventQueue();
    expect(h.notifications.visibleMessages, {'1', '2'});
  });

  test('opened here: the notifications of all its messages go', () async {
    a
      ..deliver(msg('3', conversationId: 't-3'))
      ..deliver(msg('4', conversationId: 't-3'));
    await engine.syncAll();

    await engine.openConversation('a', 't-3');
    expect(h.notifications.visibleMessages, {'1', '2'});
  });

  group('Etichette scelte (#413)', () {
    const work = 'cartella:Lavoro';

    Future<void> choose(String labelId, {bool enabled = true}) =>
        getIt<SettingsRepository>().setNotificationLabel('a', labelId, enabled: enabled);

    setUp(() async {
      await choose(work);
      a.deliver(msg('w', labelIds: const [work]));
      await engine.syncAll();
      expect(visible(), {'t-1', 't-2', 't-w'});
    });

    test('a change elsewhere that leaves it unread there keeps it, reading it removes it', () async {
      a.changeElsewhere('w', starredAttribute, true);
      await engine.syncAll();
      expect(visible(), contains('t-w'));

      a.changeElsewhere('w', readAttribute, true);
      await engine.syncAll();
      expect(visible(), {'t-1', 't-2'});
    });

    test('switched off: its notifications go at the next sync, the others stay', () async {
      await choose(work, enabled: false);
      expect(visible(), contains('t-w'));
      await engine.syncAll();
      expect(visible(), {'t-1', 't-2'});
    });

    test('switched off and the OS refuses to cancel: tried again at the next sync', () async {
      await choose(work, enabled: false);
      h.notifications.cancelFailures = 1;
      await engine.syncAll();
      expect(visible(), contains('t-w'));
      await engine.syncAll();
      expect(visible(), {'t-1', 't-2'});
    });

    test('switched on and off again while the cleanup runs: that switch off is still pending', () async {
      await choose(work, enabled: false);
      h.notifications.duringCancel = () async {
        await choose(work);
        await choose(work, enabled: false);
      };
      await engine.syncAll();
      final settings = getIt<SettingsRepository>();
      expect(await settings.turnedOffNotificationLabels('a'), [work]);
      await engine.syncAll();
      expect(await settings.turnedOffNotificationLabels('a'), isEmpty);
    });

    test('forgetting what another cleanup already forgot keeps the later switch off', () async {
      final settings = getIt<SettingsRepository>();
      await choose(work, enabled: false);
      final read = await settings.turnedOffNotificationLabels('a');
      await settings.forgetTurnedOffNotificationLabels('a', read);
      await choose(inboxLabelId, enabled: false);
      await settings.forgetTurnedOffNotificationLabels('a', read);
      expect(await settings.turnedOffNotificationLabels('a'), [inboxLabelId]);
    });

    test('one of its two Etichette switched off: it stays for the other', () async {
      a.deliver(msg('3', labelIds: const [inboxLabelId, work]));
      await engine.syncAll();
      await choose(work, enabled: false);
      await engine.syncAll();
      expect(visible(), {'t-1', 't-2', 't-3'});
    });

    test('the button of a Spam notification acts on its message, and the Conversazione opens over Spam', () async {
      await choose(spamLabelId);
      a
        ..deliver(msg('old', isRead: true, conversationId: 't-s'))
        ..deliver(msg('s', labelIds: const [spamLabelId], conversationId: 't-s'));
      await engine.syncAll();
      final inbox = getIt<InboxRepository>();
      expect(await inbox.onlyInSpam('a', 't-s'), isTrue, reason: 'the read mail of the thread does not count');
      expect(await inbox.onlyInSpam('a', 't-1'), isFalse);

      await getIt<NotificationActionUseCase>().run(
        const NotificationActionTap(
          conversation: (accountId: 'a', conversationId: 't-s'),
          action: NotificationAction.markRead,
        ),
      );
      await pumpEventQueue();
      expect(a.readCalls.expand((c) => c.$1), ['s']);
      expect(await inbox.onlyInSpam('a', 't-s'), isFalse, reason: 'all read, the thread has inbox mail too');

      a.deliver(msg('r', isRead: true, labelIds: const [spamLabelId], conversationId: 't-r'));
      await engine.syncAll();
      expect(await inbox.onlyInSpam('a', 't-r'), isTrue, reason: 'a notification that outlived the read');
    });

    test('the inbox switched off: its notifications go, and its new mail does not notify', () async {
      await choose(inboxLabelId, enabled: false);
      a.deliver(msg('3'));
      await engine.syncAll();
      expect(visible(), {'t-w'});
    });

    test('turning on an Etichetta that has unread mail does not notify it', () async {
      a.deliver(msg('old', labelIds: const ['cartella:Altro']));
      await engine.syncAll();
      await choose('cartella:Altro');
      await engine.syncAll();
      expect(visible(), {'t-1', 't-2', 't-w'});
    });

    test('a full resync (cursor expired) notifies nothing', () async {
      a
        ..deliver(msg('3', labelIds: const [work]))
        ..expireCursors();
      await engine.syncAll();
      expect(visible(), isNot(contains('t-3')));
    });

    test('read elsewhere before the cursor expired: the full resync removes its notification', () async {
      a
        ..changeElsewhere('w', readAttribute, true)
        ..expireCursors();
      await engine.syncAll();
      expect(visible(), {'t-1', 't-2'});
    });

    test('switched off and read elsewhere before a full resync: its notification goes too', () async {
      await choose(work, enabled: false);
      a
        ..changeElsewhere('w', readAttribute, true)
        ..expireCursors();
      await engine.syncAll();
      expect(visible(), {'t-1', 't-2'});
    });

    test('the button of a notification outside the inbox acts on its message', () async {
      await getIt<NotificationActionUseCase>().run(
        const NotificationActionTap(
          conversation: (accountId: 'a', conversationId: 't-w'),
          action: NotificationAction.markRead,
        ),
      );
      await pumpEventQueue();
      expect(a.readCalls.expand((c) => c.$1), ['w']);
    });
  });
}
