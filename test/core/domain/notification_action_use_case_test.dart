// The button of a notification (#211): its Azione on the Conversazione through the offline queue (ADR 0008), the real
// engine over a fake Provider, then the notification goes.
import 'package:flutter_test/flutter_test.dart';
import 'package:postino/core/data/mail_store.dart';
import 'package:postino/core/data/postino_database.dart';
import 'package:postino/core/domain/account.dart';
import 'package:postino/core/domain/conflict.dart';
import 'package:postino/core/domain/inbox_repository.dart';
import 'package:postino/core/domain/mail_action.dart';
import 'package:postino/core/domain/mail_sync.dart';
import 'package:postino/core/domain/message.dart';
import 'package:postino/core/domain/notification_action.dart';
import 'package:postino/core/domain/notification_action_use_case.dart';
import 'package:postino/core/domain/outbox_repository.dart';
import 'package:postino/core/domain/settings_repository.dart';
import 'package:postino/main.dart';

import '../../support/fake_mail_provider.dart';
import '../../support/harness.dart';

const _t = (accountId: 'a', conversationId: 't');
const _draft = OutgoingMessage(
  messageId: '<bozza@example.com>',
  from: 'a@example.com',
  to: ['b@example.com'],
  subject: 'Bozza',
  body: '<p>Ciao</p>',
);

void main() {
  late Harness h;
  late FakeMailProvider a;
  late NotificationActionUseCase useCase;

  Future<List<Message>> here() async => [
    for (final m in await getIt<InboxRepository>().watchConversation('a', 't').first) m.message,
  ];
  Future<List<IntentRow>> queued() => getIt<PostinoDatabase>().select(getIt<PostinoDatabase>().intents).get();
  Future<List<Conflict>> conflicts() => getIt<InboxRepository>().watchConflicts().first;

  setUp(() async {
    h = await Harness.create();
    a = (await h.addAccount('a'))
      ..deliver(msg('1', conversationId: 't', isRead: true))
      ..deliver(msg('2', conversationId: 't'));
    await getIt<MailSync>().syncAll();
    h.notifications.visible['a'] = {'1': _t, '2': _t};
    useCase = getIt<NotificationActionUseCase>();
  });

  test('Archivia: the unread messages of its inbox archived here and on the Provider, the notification goes', () async {
    await useCase.run(const NotificationActionTap(conversation: _t, action: NotificationAction.archive));

    expect([for (final m in await here()) valueOf(m, placementAttribute)], [Placement.inbox, Placement.archive]);
    expect([for (final c in a.actionCalls) c.$1], ['2'], reason: 'the replay is tried at once');
    expect(await queued(), isEmpty);
    expect(h.notifications.visible['a'], isEmpty);
  });

  test('offline: archived here, the voce waits in the queue', () async {
    a.goOffline();
    await useCase.run(const NotificationActionTap(conversation: _t, action: NotificationAction.archive));

    expect([for (final m in await here()) valueOf(m, placementAttribute)], [Placement.inbox, Placement.archive]);
    expect(await queued(), hasLength(1));
  });

  test('Elimina leaves alone the messages of the Conversazione outside the inbox', () async {
    a.deliver(msg('3', conversationId: 't', labelIds: const [sentLabelId]));
    await getIt<MailSync>().syncAll();
    await useCase.run(const NotificationActionTap(conversation: _t, action: NotificationAction.delete));

    expect(
      [for (final m in await here()) valueOf(m, placementAttribute)],
      [Placement.inbox, Placement.trash, Placement.archive],
    );
  });

  test('without the replay (a background engine not owning the sync yet): queued and applied here only', () async {
    await useCase.run(const NotificationActionTap(conversation: _t, action: NotificationAction.archive), replay: false);

    expect(valueOf((await here()).last, placementAttribute), Placement.archive);
    expect(await queued(), hasLength(1));
    expect(a.actionCalls, isEmpty);
    expect(h.notifications.visible['a'], isEmpty);
  });

  test("in the app's isolate the replay takes a pending Bozza along, as every Azione's does", () async {
    await getIt<OutboxRepository>().saveDraft('a', _draft, updatedAt: 0);
    await useCase.run(const NotificationActionTap(conversation: _t, action: NotificationAction.archive));

    expect(a.draftCalls, hasLength(1));
  });

  test('Da ricollegare: the Azione waits in the queue, no replay', () async {
    await getIt<MailStore>().setStatus('a', AccountStatus.daRicollegare);
    await useCase.run(const NotificationActionTap(conversation: _t, action: NotificationAction.markRead));

    expect([for (final m in await here()) m.isRead], [true, true]);
    expect(await queued(), isNotEmpty);
    expect(a.actionCalls, isEmpty);
  });

  test('Stella: the new message is still unread, yet the notification goes', () async {
    await useCase.run(const NotificationActionTap(conversation: _t, action: NotificationAction.star));

    expect([for (final m in await here()) m.isStarred], [false, true]);
    expect(h.notifications.visible['a'], isEmpty);
  });

  test('archived elsewhere already: no Conflitto, the value is the wanted one', () async {
    a.changeElsewhere('2', placementAttribute, Placement.archive);
    await useCase.run(const NotificationActionTap(conversation: _t, action: NotificationAction.archive));

    expect(await conflicts(), isEmpty);
    expect(await queued(), isEmpty);
    expect(valueOf((await here()).last, placementAttribute), Placement.archive);
  });

  group('Copia codice (#466)', () {
    const tap = NotificationActionTap(conversation: _t, action: NotificationAction.copyCode, messageId: '4');

    setUp(() async {
      a.deliver(msg('4', conversationId: 't', snippet: 'Il tuo codice di verifica è 482 913'));
      await getIt<MailSync>().syncAll();
      h.notifications.visible['a'] = {'2': _t, '4': _t};
    });

    Future<Placement> placement(String id) async =>
        valueOf((await here()).firstWhere((m) => m.id == id), placementAttribute) as Placement;

    test('the code copied, its message alone to the Cestino, its notification gone', () async {
      await useCase.run(tap);

      expect(h.clipboard.copied, ['482913']);
      expect(await placement('4'), Placement.trash);
      expect(await placement('2'), Placement.inbox, reason: 'another message of the Conversazione stays');
      expect(h.notifications.visible['a']!.keys, ['2']);
      expect(await queued(), isEmpty, reason: 'the replay is tried at once');
    });

    test('in a background engine: copied and queued, without the replay', () async {
      await useCase.run(tap, replay: false);

      expect(h.clipboard.copied, ['482913']);
      expect(await placement('4'), Placement.trash);
      expect(await queued(), hasLength(1));
      expect(a.actionCalls, isEmpty);
    });

    test('with the deletion off the message stays', () async {
      await getIt<SettingsRepository>().setDeletesCopiedCode(enabled: false);
      await useCase.run(tap);

      expect(h.clipboard.copied, ['482913']);
      expect(await placement('4'), Placement.inbox);
      expect(await queued(), isEmpty);
    });

    test('the copy refused: the message stays, with its code', () async {
      h.clipboard.failure = StateError('refused');
      await useCase.run(tap);

      expect(await placement('4'), Placement.inbox);
      expect(h.notifications.visible['a']!.keys, contains('4'));
    });

    test('a message gone meanwhile, or without a code: nothing', () async {
      await useCase.run(
        const NotificationActionTap(conversation: _t, action: NotificationAction.copyCode, messageId: 'x'),
      );
      await useCase.run(
        const NotificationActionTap(conversation: _t, action: NotificationAction.copyCode, messageId: '2'),
      );
      await useCase.run(const NotificationActionTap(conversation: _t, action: NotificationAction.copyCode));

      expect(h.clipboard.copied, isEmpty);
      expect([await placement('2'), await placement('4')], [Placement.inbox, Placement.inbox]);
    });
  });
}
