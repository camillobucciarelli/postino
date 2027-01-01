// Elimina definitivamente (#378) through the offline queue, with the real database, sync engine and queue over the fake
// Provider: deleted only what is in the Cestino at that moment, whatever is queued before it; never a Conflitto.
import 'package:flutter_test/flutter_test.dart';
import 'package:postino/core/data/mail_store.dart';
import 'package:postino/core/data/postino_database.dart';
import 'package:postino/core/data/search_store.dart';
import 'package:postino/core/data/sync_engine.dart';
import 'package:postino/core/domain/inbox_repository.dart';
import 'package:postino/core/domain/mail_action.dart';
import 'package:postino/core/domain/mail_provider.dart';
import 'package:postino/core/domain/message.dart';
import 'package:postino/core/domain/result.dart';
import 'package:postino/core/domain/search_query_parser.dart';
import 'package:postino/main.dart';

import '../../support/fake_mail_provider.dart';
import '../../support/harness.dart';

const _hold = Duration(seconds: 10);
const _forGood = DeletePermanently();

void main() {
  late Harness h;
  late FakeMailProvider a;
  late SyncEngine engine;
  late PostinoDatabase db;

  Future<List<String>> list(String labelId) async => [
    for (final e in await getIt<InboxRepository>().watchMessages('a', labelId).first) e.message.id,
  ];
  Future<List<String>> found() async => [
    for (final e in await SearchStore(db).watchLocal(parseSearchQuery('oggetto').inLabel(trashLabelId)).first)
      e.message.id,
  ];
  Future<List<IntentRow>> queued() => db.select(db.intents).get();
  Future<bool> there(String id) async => switch (await a.initialSync()) {
    Ok(:final value) => value.messages.any((m) => m.id == id),
    Err(:final failure) => fail('$failure'),
  };

  /// Nothing waits, and nothing is asked of the user.
  Future<void> settled() async {
    expect(await queued(), isEmpty);
    expect(await getIt<InboxRepository>().watchConflicts().first, isEmpty);
  }

  /// The device is offline: no call reaches the Provider.
  void offline() {
    h.connectivity.online = false;
    a.goOffline();
  }

  Future<void> online() async {
    a.goOnline();
    h.connectivity.online = true;
    await engine.syncAll();
  }

  setUp(() async {
    h = await Harness.create();
    db = getIt<PostinoDatabase>();
    a = (await h.addAccount('a'))
      ..deliver(msg('1', labelIds: const [trashLabelId]))
      ..deliver(msg('2'));
    engine = getIt<SyncEngine>();
    await engine.syncAll();
  });

  test('offline it leaves the Cestino and its search at once, and the Provider once back online', () async {
    offline();
    await engine.act('a', ['1'], _forGood);
    expect(await list(trashLabelId), isEmpty);
    expect(await found(), isEmpty);
    expect(
      await getIt<InboxRepository>().watchConversation('a', 't-1', view: inboxLabelId).first,
      isEmpty,
      reason: 'it is in no other view either',
    );
    expect((await queued()).single.wanted, 'deleted');

    await online();
    expect(await there('1'), isFalse);
    expect(await getIt<MailStore>().hasMessage('a', '1'), isFalse);
    await settled();
  });

  test('a sync that still has the message does not bring it back while the voce waits', () async {
    offline();
    await engine.act('a', ['1'], _forGood);
    await db.messagesDao.applySync(
      'a',
      SyncBatch(
        cursor: 'x',
        messages: [
          msg('1', isStarred: true, labelIds: const [trashLabelId]),
        ],
      ),
    );
    expect(await list(trashLabelId), isEmpty);
    expect(await found(), isEmpty);
  });

  test('only the messages in the Cestino: the others of the Conversazione stay', () async {
    a
      ..deliver(msg('3', conversationId: 't-1'))
      ..deliver(msg('4', conversationId: 't-1', labelIds: const []));
    await engine.syncAll();
    await engine.act('a', ['1', '3', '4'], _forGood);
    expect([for (final c in a.actionCalls) c.$1], ['1']);
    expect(await there('1'), isFalse);
    expect(await there('3'), isTrue);
    expect(await there('4'), isTrue);
    expect(await list(inboxLabelId), unorderedEquals(['2', '3']));
  });

  test('restored elsewhere before the voce goes: not deleted, back here where it is now, no Conflitto', () async {
    offline();
    await engine.act('a', ['1'], _forGood);
    a.changeElsewhere('1', placementAttribute, Placement.inbox);
    await online();
    expect(await there('1'), isTrue);
    expect(await list(inboxLabelId), contains('1'));
    expect(await list(trashLabelId), isEmpty);
    await settled();
  });

  test('gone from the Provider: the voce is dropped in silence', () async {
    offline();
    await engine.act('a', ['1'], _forGood);
    a.removeRemotely('1');
    await online();
    expect(await list(trashLabelId), isEmpty);
    expect(await h.errorLog.read(), isNot(contains('action replay')));
    await settled();
  });

  test('refused by the Provider: back in the Cestino', () async {
    offline();
    await engine.act('a', ['1'], _forGood);
    a.placementFailure = const RejectedFailure('no');
    await online();
    expect(await list(trashLabelId), ['1']);
    expect(await found(), ['1']);
    await settled();
  });

  group('with Azioni queued before it', () {
    test('Elimina offline, then for good: deleted, through the Cestino', () async {
      offline();
      await engine.act('a', ['2'], const Delete());
      await engine.act('a', ['2'], _forGood);
      expect((await queued()).single.expected, 'inbox');
      await online();
      expect([for (final c in a.actionCalls) c.$2], [_forGood, const Delete(), _forGood]);
      expect(await there('2'), isFalse);
      await settled();
    });

    test('the same, moved elsewhere meanwhile: not deleted, and it shows where it is', () async {
      offline();
      await engine.act('a', ['2'], const Delete());
      await engine.act('a', ['2'], _forGood);
      a.changeElsewhere('2', placementAttribute, Placement.snoozed);
      await online();
      expect([for (final c in a.actionCalls) c.$2], [_forGood]);
      expect(await there('2'), isTrue);
      expect(await list(snoozedLabelId), ['2']);
      await settled();
    });

    test('the same, the deletion refused once in the Cestino: it is there, not where it was before', () async {
      offline();
      await engine.act('a', ['2'], const Delete());
      await engine.act('a', ['2'], _forGood);
      a.purgeFailure = const RejectedFailure('refused');
      await online();
      expect(await list(trashLabelId), contains('2'));
      expect(await list(inboxLabelId), isEmpty);
      await settled();
    });

    test('Ripristina, Elimina, then for good, all offline: deleted', () async {
      offline();
      await engine.act('a', ['1'], const Restore());
      await engine.act('a', ['1'], const Delete());
      await engine.act('a', ['1'], _forGood);
      await online();
      expect([for (final c in a.actionCalls) c.$2], [_forGood]);
      expect(await there('1'), isFalse);
      await settled();
    });

    test('Ripristina offline: it is not in the Cestino, and for good changes nothing', () async {
      offline();
      await engine.act('a', ['1'], const Restore());
      await engine.act('a', ['1'], _forGood);
      expect((await queued()).single.wanted, 'inbox');
      await online();
      expect(await there('1'), isTrue);
      expect(await list(inboxLabelId), contains('1'));
    });

    test('Elimina over a Conflitto, then for good: deleted, and the Conflitto closes', () async {
      offline();
      await engine.act('a', ['2'], const Archive());
      a.changeElsewhere('2', placementAttribute, Placement.snoozed);
      await online();
      expect(await getIt<InboxRepository>().watchConflicts().first, hasLength(1));
      offline();
      await engine.act('a', ['2'], const Delete());
      await engine.act('a', ['2'], _forGood);
      await online();
      expect(await there('2'), isFalse);
      await settled();
    });

    test(
      'Elimina over a forced Azione, then for good: what it expected is unknown, so it is only in the Cestino',
      () async {
        offline();
        await engine.act('a', ['2'], const Archive());
        a.changeElsewhere('2', placementAttribute, Placement.snoozed);
        await online();
        offline();
        final conflict = (await getIt<InboxRepository>().watchConflicts().first).single;
        await engine.resolveConflict(conflict, keepMine: true);
        await engine.act('a', ['2'], const Delete());
        await engine.act('a', ['2'], _forGood);
        await online();
        expect(await there('2'), isTrue);
        expect(await list(trashLabelId), contains('2'));
        await settled();
      },
    );

    for (final connected in [true, false]) {
      test('Elimina whose answer was lost (the device ${connected ? 'connected' : 'already offline'}), the message '
          'restored elsewhere since: only in the Cestino', () async {
        h.connectivity.online = connected;
        a.loseAnswer = true;
        await engine.act('a', ['2'], const Delete());
        offline();
        a.changeElsewhere('2', placementAttribute, Placement.inbox);
        await engine.act('a', ['2'], _forGood);
        await online();
        expect(await there('2'), isTrue);
        expect(await list(trashLabelId), contains('2'));
        await settled();
      });
    }

    test('Ripristina whose answer was lost, then Elimina: it is not in the Cestino, and only goes there', () async {
      h.connectivity.online = false;
      a.loseAnswer = true;
      await engine.act('a', ['1'], const Restore());
      offline();
      await engine.act('a', ['1'], const Delete());
      await engine.act('a', ['1'], _forGood);
      await online();
      expect(await there('1'), isTrue);
      expect(await list(trashLabelId), contains('1'));
      await settled();
    });

    test('Elimina whose answer was lost, and nobody touched it: deleted from the Cestino', () async {
      a.loseAnswer = true;
      await engine.act('a', ['2'], const Delete());
      await engine.act('a', ['2'], _forGood);
      expect(await there('2'), isFalse);
      await settled();
    });

    test('the Annulla of an earlier Elimina still on screen takes nothing back', () async {
      await engine.act('a', ['2'], const Delete(), hold: _hold);
      await engine.act('a', ['2'], _forGood);
      expect(await engine.cancelAction('a', ['2'], const Delete()), isFalse);
      expect(await there('2'), isFalse);
      expect(await list(inboxLabelId), isEmpty);
      await settled();
    });

    test('nor does it offline, where a momento di ritorno was cleared too', () async {
      await engine.act('a', ['2'], Snooze(h.clock.now().add(const Duration(days: 1))));
      offline();
      await engine.act('a', ['2'], const Delete(), hold: _hold);
      await engine.act('a', ['2'], _forGood);
      expect(await engine.cancelAction('a', ['2'], const Delete()), isFalse);
      expect(await getIt<MailStore>().snoozes.of('a'), isEmpty);
      await online();
      expect(await there('2'), isFalse);
    });

    test('an Etichetta or a Stella waiting on the message goes after it, so never', () async {
      offline();
      await engine.act('a', ['1'], const ApplyLabel('Label_12'));
      await engine.act('a', ['1'], const Star());
      await engine.act('a', ['1'], _forGood);
      await online();
      expect([for (final c in a.actionCalls) c.$2], [_forGood]);
      await settled();
    });
  });

  test('an Azione that comes after it changes nothing: no way back', () async {
    offline();
    await engine.act('a', ['1'], _forGood);
    await engine.act('a', ['1'], const Archive());
    await engine.act('a', ['1'], const Restore());
    expect((await queued()).single.wanted, 'deleted');
    await online();
    expect(await there('1'), isFalse);
  });

  // IMAP: a move gives the message another id.
  group('the message has another id since', () {
    Future<void> sync({required List<String> removed, required Message arrived}) =>
        db.messagesDao.applySync('a', SyncBatch(cursor: 'x', removedMessageIds: removed, messages: [arrived]));

    setUp(() async {
      offline();
      await engine.act('a', ['1'], _forGood);
    });

    test('in the Cestino: hidden under the new one too, and forgotten once deleted', () async {
      await sync(
        removed: ['1'],
        arrived: msg('1b', messageId: '<1@example.com>', labelIds: const [trashLabelId]),
      );
      expect(await list(trashLabelId), isEmpty);
      await db.intentsDao.done('a', '1', placementAttribute, 'deleted');
      expect(await list(trashLabelId), isEmpty);
      expect(await getIt<MailStore>().hasMessage('a', '1b'), isFalse);
    });

    test('in the Cestino, and the Provider no longer knows the old one: nothing was deleted, and it shows', () async {
      await sync(
        removed: ['1'],
        arrived: msg('1b', messageId: '<1@example.com>', labelIds: const [trashLabelId]),
      );
      a
        ..goOnline()
        ..removeRemotely('1');
      await engine.replayActions('a');
      expect([for (final c in a.actionCalls) c.$1], ['1']);
      expect(await list(trashLabelId), ['1b']);
    });

    test('restored elsewhere: it shows, and stays', () async {
      await sync(
        removed: ['1'],
        arrived: msg('1b', messageId: '<1@example.com>'),
      );
      expect(await list(inboxLabelId), contains('1b'));
      await db.intentsDao.done('a', '1', placementAttribute, 'deleted');
      expect(await list(inboxLabelId), contains('1b'));
    });

    test('another copy in the Cestino beside it is another message: it stays', () async {
      await sync(
        removed: const [],
        arrived: msg('copy', messageId: '<1@example.com>', labelIds: const [trashLabelId]),
      );
      expect(await list(trashLabelId), ['copy']);
      await db.intentsDao.done('a', '1', placementAttribute, 'deleted');
      expect(await list(trashLabelId), ['copy']);
    });
  });
}
