// Svuota Cestino (#378) with the real database, sync engine and queue over the fake Provider. In doubt a message stays;
// nothing outside the Cestino of that Account is ever deleted.
import 'dart:async';

import 'package:drift/drift.dart' show Value;
import 'package:flutter_test/flutter_test.dart';
import 'package:postino/core/data/mail_store.dart';
import 'package:postino/core/data/postino_database.dart';
import 'package:postino/core/data/search_store.dart';
import 'package:postino/core/data/sync_engine.dart';
import 'package:postino/core/domain/account.dart';
import 'package:postino/core/domain/inbox_repository.dart';
import 'package:postino/core/domain/mail_action.dart';
import 'package:postino/core/domain/message.dart';
import 'package:postino/core/domain/result.dart';
import 'package:postino/core/domain/search_query_parser.dart';
import 'package:postino/main.dart';

import '../../support/fake_mail_provider.dart';
import '../../support/harness.dart';

const _hold = Duration(seconds: 10);
const _trashed = [trashLabelId];

void main() {
  late Harness h;
  late FakeMailProvider a;
  late SyncEngine engine;
  late PostinoDatabase db;

  Future<List<String>> list(String labelId, [String account = 'a']) async => [
    for (final e in await getIt<InboxRepository>().watchMessages(account, labelId).first) e.message.id,
  ];
  Future<List<IntentRow>> queued() => db.select(db.intents).get();
  Future<bool> here(String id) => getIt<MailStore>().hasMessage('a', id);
  Future<AccountStatus> status() async => (await getIt<MailStore>().accounts()).first.status;

  setUp(() async {
    h = await Harness.create();
    db = getIt<PostinoDatabase>();
    a = await h.addAccount('a');
    for (final id in ['1', '2', '3', '4', '5']) {
      a.deliver(msg(id, labelIds: _trashed), signal: false);
    }
    a.deliver(msg('i'), signal: false);
    engine = getIt<SyncEngine>();
    await engine.syncAll();
  });

  group('the snapshot of the confirm', () {
    test('everything in the Cestino goes, older than 90 days too; the rest of the mailbox stays', () async {
      a
        ..deliverOutsideWindow(msg('old', labelIds: _trashed, date: DateTime.utc(2019)))
        ..deliverOutsideWindow(msg('kept', date: DateTime.utc(2019)));
      expect(await engine.emptyTrash('a'), isTrue);
      for (final id in ['1', '2', '3', '4', '5', 'old']) {
        expect(a.has(id), isFalse, reason: id);
      }
      expect(a.has('i'), isTrue);
      expect(a.has('kept'), isTrue);
      expect(await list(trashLabelId), isEmpty);
      expect(await list(inboxLabelId), ['i']);
    });

    test('one that comes to the Cestino while it empties stays', () async {
      a.onPurge = (n) async {
        if (n == 1) a.deliver(msg('later', labelIds: _trashed), signal: false);
      };
      expect(await engine.emptyTrash('a'), isTrue);
      expect(a.has('later'), isTrue);
      await engine.syncAll();
      expect(await list(trashLabelId), ['later']);
    });

    test('it is read at once, not behind a sync that runs: what comes meanwhile stays', () async {
      a.hold = Completer();
      final sync = engine.syncAll();
      final emptied = engine.emptyTrash('a');
      await pumpEventQueue();
      expect(a.trashCalls, 1);
      a.deliver(msg('later', labelIds: _trashed), signal: false);
      a.hold!.complete();
      expect(await emptied, isTrue);
      await sync;
      expect(a.has('later'), isTrue);
    });

    test('a Cestino the Provider does not open is not an empty one', () async {
      a.trashFailure = const RejectedFailure('no');
      expect(await engine.emptyTrash('a'), isFalse);
      expect(await list(trashLabelId), hasLength(5));
    });
  });

  group('restored elsewhere while it empties', () {
    for (final (moment, hook) in [('before its batch', 1), ('between two batches', 2)]) {
      test('$moment: it survives, and it is not said to be left over', () async {
        a.onPurge = (n) async {
          if (n == hook) a.changeElsewhere('5', placementAttribute, Placement.inbox);
        };
        expect(await engine.emptyTrash('a'), isTrue);
        expect(a.has('5'), isTrue);
        await engine.syncAll();
        expect(await list(inboxLabelId), unorderedEquals(['i', '5']));
      });
    }
  });

  group('the offline queue', () {
    test('a Ripristina still to send goes first: the message is back, not deleted', () async {
      a.goOffline();
      await engine.act('a', ['3'], const Restore());
      a.goOnline();
      expect(await engine.emptyTrash('a'), isTrue);
      expect(a.message('3').labelIds, contains(inboxLabelId));
      expect(await list(inboxLabelId), unorderedEquals(['i', '3']));
    });

    test('one the Provider does not take keeps its message, and the Cestino is not empty', () async {
      a.goOffline();
      await engine.act('a', ['3'], const Restore());
      a
        ..goOnline()
        ..placementFailure = const OfflineFailure();
      expect(await engine.emptyTrash('a'), isFalse);
      expect(a.has('3'), isTrue);
      expect((await queued()).single.messageId, '3');
      expect(a.has('1'), isFalse, reason: 'the others go');
    });

    test('a Ripristina still within its Annulla keeps its message', () async {
      await engine.act('a', ['3'], const Restore(), hold: _hold);
      expect(await engine.emptyTrash('a'), isFalse);
      expect(a.has('3'), isTrue);
      expect(await here('3'), isTrue);
    });

    test('an Etichetta still to send keeps its message', () async {
      a.setLabelFailure = const OfflineFailure();
      await engine.act('a', ['3'], const ApplyLabel('Label_12'));
      expect(await engine.emptyTrash('a'), isFalse);
      expect(a.has('3'), isTrue);
    });

    test('letto and Stella do not: the message goes with them', () async {
      a.failSetRead = true;
      await engine.act('a', ['3'], const MarkRead());
      expect(await queued(), hasLength(1));
      expect(await engine.emptyTrash('a'), isTrue);
      expect(a.has('3'), isFalse);
      expect(await queued(), isEmpty);
    });

    test('a Conflitto keeps its message', () async {
      a.goOffline();
      await engine.act('a', ['i'], const Archive());
      a
        ..changeElsewhere('i', placementAttribute, Placement.trash)
        ..goOnline();
      await engine.syncAll();
      expect(await getIt<InboxRepository>().watchConflicts().first, hasLength(1));
      expect(await engine.emptyTrash('a'), isFalse);
      expect(a.has('i'), isTrue);
      expect(await getIt<InboxRepository>().watchConflicts().first, hasLength(1));
    });

    test('a Ripristina made while it empties wins, up to the last moment', () async {
      a.onConfirm = (n) async {
        if (n == 1) await engine.act('a', ['2'], const Restore(), replay: false);
      };
      await engine.emptyTrash('a');
      expect(a.has('2'), isTrue);
      await engine.syncAll();
      expect(a.message('2').labelIds, contains(inboxLabelId));
      expect(await list(inboxLabelId), unorderedEquals(['i', '2']));
    });

    test('restored and deleted again while it empties: later than the confirm, it stays', () async {
      a.onPurge = (n) async {
        if (n != 1) return;
        unawaited(engine.act('a', ['5'], const Restore()));
        unawaited(engine.act('a', ['5'], const Delete()));
      };
      expect(await engine.emptyTrash('a'), isFalse);
      expect(a.has('5'), isTrue);
    });
  });

  group('a move of the user after the confirm, before the list is read, gives the message a new id (IMAP)', () {
    late Future<bool> emptied;

    /// The confirm, with the connection of the list still opening.
    Future<void> confirmed() async {
      a
        ..idsChange = true
        ..beforeTrash = Completer();
      emptied = engine.emptyTrash('a');
      await pumpEventQueue();
      expect(a.trashCalls, 1);
    }

    /// The Provider has [id] in the Cestino under another one.
    void moved(String id) => a
      ..removeRemotely(id, signal: false)
      ..deliver(msg('moved', messageId: '<$id@example.com>', labelIds: _trashed), signal: false);

    Future<void> stays() async {
      a.beforeTrash!.complete();
      expect(await emptied, isFalse);
      expect(a.has('moved'), isTrue);
      expect(a.has('1'), isFalse, reason: 'the others go');
    }

    for (final synced in [false, true]) {
      final when = synced ? ', its row here replaced' : '';
      test('an Elimina$when: it stays', () async {
        await confirmed();
        await engine.act('a', ['i'], const Delete());
        moved('i');
        if (synced) await engine.syncAll();
        await stays();
      });

      test('an Elimina once its Annulla is over$when: it stays', () async {
        await confirmed();
        await engine.act('a', ['i'], const Delete(), hold: _hold);
        h.clock.advance(_hold);
        await pumpEventQueue();
        await engine.replayActions('a');
        expect(await queued(), isEmpty);
        moved('i');
        if (synced) await engine.syncAll();
        await stays();
      });
    }

    test('an Azione at the last moment, on the id it has here: it stays', () async {
      moved('5');
      // Many at once: their Message-IDs take longer to read than the queue.
      final many = [for (var i = 0; i < 20; i++) 'gone$i', '5'];
      a
        ..idsChange = true
        ..purgeBatch = 10
        ..onConfirm = (_) async => unawaited(engine.act('a', many, const Restore(), replay: false));
      expect(await engine.emptyTrash('a'), isFalse);
      expect(a.has('moved'), isTrue);
      expect(a.has('1'), isFalse);
    });

    test('without a Message-ID nothing tells which one it is: those without stay, the others go', () async {
      for (final id in ['x', 'y']) {
        a.deliver(msg(id, messageId: '', labelIds: id == 'x' ? const [inboxLabelId] : _trashed), signal: false);
      }
      await engine.syncAll();
      await confirmed();
      await engine.act('a', ['x'], const Delete());
      a
        ..removeRemotely('x', signal: false)
        ..deliver(msg('moved', messageId: '', labelIds: _trashed), signal: false);
      await stays();
      expect(a.has('y'), isTrue);
    });

    test('two Azioni at once keep their order, and both messages stay', () async {
      await confirmed();
      a.placementFailure = const OfflineFailure();
      final first = engine.act('a', ['i', '5'], const Delete());
      final second = engine.act('a', ['i'], const Archive());
      await Future.wait([first, second]);
      expect([for (final v in await queued()) (v.messageId, v.wanted)], [('i', Placement.archive.name)]);
      a.beforeTrash!.complete();
      expect(await emptied, isFalse);
      expect(a.has('5'), isTrue);
      expect(a.has('1'), isFalse);
    });

    for (final keepMine in [true, false]) {
      test('a Conflitto the user closes (keepMine: $keepMine): its message stays', () async {
        a.goOffline();
        await engine.act('a', ['i'], const Archive());
        a
          ..changeElsewhere('i', placementAttribute, Placement.trash)
          ..goOnline();
        await engine.syncAll();
        final conflict = (await getIt<InboxRepository>().watchConflicts().first).single;
        await confirmed();
        await engine.resolveConflict(conflict, keepMine: keepMine);
        // In the Cestino again under a new id, if it ever left it.
        moved('i');
        await stays();
      });
    }

    test('the Annulla of a Ripristina: it stays', () async {
      await engine.act('a', ['2'], const Restore(), hold: _hold);
      await confirmed();
      expect(await engine.cancelAction('a', ['2'], const Restore()), isTrue);
      moved('2');
      await stays();
    });
  });

  test(
    'an Elimina still to send at the confirm that went under a new id after the list is told as left (IMAP)',
    () async {
      a
        ..idsChange = true
        ..placementFailure = const OfflineFailure();
      await engine.act('a', ['i'], const Delete());
      a
        ..placementFailure = null
        ..afterTrash = Completer();
      final emptied = engine.emptyTrash('a');
      await pumpEventQueue();
      expect(a.trashCalls, 1);
      await engine.replayActions('a');
      a
        ..removeRemotely('i', signal: false)
        ..deliver(msg('moved', messageId: '<i@example.com>', labelIds: _trashed), signal: false);
      await engine.syncAll();
      a.afterTrash!.complete();
      expect(await emptied, isFalse);
      expect(a.has('moved'), isTrue);
      a.afterTrash = null;
      expect(await engine.emptyTrash('a'), isTrue, reason: 'asked again');
      expect(a.has('moved'), isFalse);
    },
  );

  group('an Elimina still to send is part of what was confirmed', () {
    for (final (moment, hold) in [('offline', null), ('within its Annulla', _hold)]) {
      test('$moment: it goes for good', () async {
        if (hold == null) a.goOffline();
        await engine.act('a', ['i'], const Delete(), hold: hold);
        a.goOnline();
        expect(await list(trashLabelId), contains('i'));
        expect(await engine.emptyTrash('a'), isTrue);
        expect(a.has('i'), isFalse);
        expect(await queued(), isEmpty);
        expect(await list(trashLabelId), isEmpty);
      });
    }

    test('its message moved elsewhere meanwhile is not deleted', () async {
      a.goOffline();
      await engine.act('a', ['i'], const Delete());
      a
        ..changeElsewhere('i', placementAttribute, Placement.archive)
        ..goOnline();
      await engine.emptyTrash('a');
      expect(a.has('i'), isTrue);
    });

    test('its answer lost: the message may have been restored since, so it stays in the Cestino', () async {
      a.loseAnswer = true;
      await engine.act('a', ['i'], const Delete());
      a.changeElsewhere('i', placementAttribute, Placement.inbox);
      expect(await engine.emptyTrash('a'), isFalse);
      expect(a.message('i').labelIds, _trashed);
      expect(await list(trashLabelId), ['i']);
      expect(await engine.emptyTrash('a'), isTrue, reason: 'confirmed again, it is certain');
      expect(a.has('i'), isFalse);
    });
  });

  group('interrupted before an Elimina still to send went, it is an ordinary Elimina again', () {
    /// [id] shows in the Cestino, and a later sync moves it there and no further.
    Future<void> onlyInTrash(String id) async {
      expect(await list(trashLabelId), contains(id));
      expect((await queued()).single.wanted, 'trash');
      a.placementFailure = null;
      await engine.syncAll();
      expect(a.message(id).labelIds, _trashed);
      expect(await list(trashLabelId), contains(id));
      expect(await queued(), isEmpty);
    }

    setUp(() async {
      a.goOffline();
      await engine.act('a', ['i'], const Delete());
      a
        ..goOnline()
        ..placementFailure = const OfflineFailure();
    });

    test('by the network', () async {
      expect(await engine.emptyTrash('a'), isFalse);
      final voce = (await queued()).single;
      expect((voce.expected, voce.attempted), ('inbox', false));
      await onlyInTrash('i');
    });

    test('by an error nobody expected', () async {
      a.onPurge = (_) async => throw StateError('boom');
      expect(await engine.emptyTrash('a'), isFalse);
      await onlyInTrash('i');
    });

    test('a write that may have arrived is still known', () async {
      await db.update(db.intents).write(const IntentsCompanion(attempted: Value(true)));
      expect(await engine.emptyTrash('a'), isFalse);
      expect((await queued()).single.attempted, isTrue);
    });

    test('one the user had already eliminato definitivamente stays so', () async {
      await engine.act('a', ['i'], const DeletePermanently());
      expect(await engine.emptyTrash('a'), isFalse);
      expect((await queued()).single.wanted, 'deleted');
      expect(await list(trashLabelId), isNot(contains('i')));
    });

    test('one the user eliminates definitivamente meanwhile too', () async {
      a.onPurge = (n) async {
        if (n == 1) await engine.act('a', ['i'], const DeletePermanently(), replay: false);
      };
      expect(await engine.emptyTrash('a'), isFalse);
      expect((await queued()).single.wanted, 'deleted');
    });
  });

  test(
    'interrupted, a message that never left the Cestino has nothing to send: restored elsewhere since, it stays so',
    () async {
      a.goOffline();
      await engine.act('a', ['1'], const Restore());
      await engine.act('a', ['1'], const Delete());
      a
        ..goOnline()
        ..placementFailure = const OfflineFailure();
      expect(await engine.emptyTrash('a'), isFalse);
      expect(await list(trashLabelId), ['1']);
      expect(await queued(), isEmpty);
      a
        ..placementFailure = null
        ..changeElsewhere('1', placementAttribute, Placement.inbox);
      await engine.syncAll();
      expect(a.message('1').labelIds, contains(inboxLabelId));
      expect(await list(inboxLabelId), contains('1'));
    },
  );

  test('another Account is never touched', () async {
    final b = (await h.addAccount('b'))..deliver(msg('1', labelIds: _trashed));
    await engine.syncAll();
    expect(await engine.emptyTrash('a'), isTrue);
    expect(b.has('1'), isTrue);
    expect(b.trashCalls, 0);
    expect(b.purgeCalls, isEmpty);
    expect(await list(trashLabelId, 'b'), ['1']);
  });

  test('an Annulla at the end of its window holds: the moment is that of the tap', () async {
    await engine.act('a', ['i'], const Delete(), hold: _hold);
    a.beforeTrash = Completer();
    final emptied = engine.emptyTrash('a');
    await pumpEventQueue();
    // Converted only once the list is read: until then it is held.
    h.clock.advance(_hold - const Duration(milliseconds: 50));
    final cancelled = engine.cancelAction('a', ['i'], const Delete());
    h.clock.advance(const Duration(milliseconds: 100));
    expect(await cancelled, isTrue);
    a.beforeTrash!.complete();
    await emptied;
    expect(a.has('i'), isTrue);
    expect(await list(inboxLabelId), ['i']);
  });

  test('the Annulla window of an Azione starts at the tap too', () async {
    a.beforeTrash = Completer();
    final emptied = engine.emptyTrash('a');
    await pumpEventQueue();
    final until = h.clock.now().add(_hold);
    final acted = engine.act('a', ['i'], const Delete(), hold: _hold);
    h.clock.advance(const Duration(seconds: 1));
    await acted;
    expect((await queued()).single.heldUntil, until.millisecondsSinceEpoch);
    a.beforeTrash!.complete();
    await emptied;
  });

  test('a Message-ID that cannot be read: the Azione is done, nothing more is deleted', () async {
    // An engine over it, which takes the sync over from that of the setUp.
    await engine.stop();
    await getIt.resetLazySingleton<SyncEngine>();
    await getIt.unregister<MailStore>();
    getIt.registerSingleton<MailStore>(_Unreadable(db));
    engine = getIt<SyncEngine>();
    a.onPurge = (n) async {
      if (n == 2) await engine.act('a', ['i'], const Archive(), replay: false);
    };
    expect(await engine.emptyTrash('a'), isFalse);
    expect(await list(inboxLabelId), isEmpty);
    expect(
      [
        for (final id in ['1', '2', '3', '4', '5'])
          if (a.has(id)) id,
      ],
      hasLength(3),
      reason: 'the first batch only',
    );
  });

  group('interrupted', () {
    /// What was deleted is gone here, the rest is in the Cestino, and the next time finishes.
    Future<void> halfway({required int gone, Future<void> Function()? recover}) async {
      expect(await engine.emptyTrash('a'), isFalse);
      final left = [
        for (final id in ['1', '2', '3', '4', '5'])
          if (a.has(id)) id,
      ];
      expect(left, hasLength(5 - gone));
      expect(await list(trashLabelId), unorderedEquals(left));
      a.purgeBatchFailure = null;
      await recover?.call();
      expect(await engine.emptyTrash('a'), isTrue);
      expect(await list(trashLabelId), isEmpty);
    }

    test('by the network', () async {
      a.onPurge = (n) async => n == 2 ? a.goOffline() : null;
      await halfway(
        gone: 2,
        recover: () async {
          a
            ..onPurge = null
            ..goOnline();
        },
      );
    });

    test('by a refusal, halfway through a batch', () async {
      a
        ..purgeBatchFailure = ((n) => n == 2 ? const RejectedFailure('no') : null)
        ..purgedBeforeFailure = 1;
      await halfway(gone: 3);
    });

    test('by a rate limit: the Account waits for its deadline, nothing is asked before', () async {
      final until = h.clock.now().add(const Duration(minutes: 3));
      a.purgeBatchFailure = (n) => n == 2 ? RateLimitFailure(retryAfter: until) : null;
      await halfway(
        gone: 2,
        recover: () async {
          final asked = a.trashCalls;
          final syncs = a.syncCalls;
          expect(await engine.emptyTrash('a'), isFalse);
          await engine.syncAll();
          expect((a.trashCalls, a.syncCalls), (asked, syncs));
          h.clock.advance(const Duration(minutes: 4));
        },
      );
    });

    test('by a refused sign-in: the Account is Da ricollegare', () async {
      a.purgeBatchFailure = (n) => n == 2 ? const AuthFailure() : null;
      await halfway(
        gone: 2,
        recover: () async {
          expect(await status(), AccountStatus.daRicollegare);
          expect(await engine.emptyTrash('a'), isFalse);
          await getIt<MailStore>().setStatus('a', AccountStatus.attivo);
        },
      );
    });

    test('by the removal of the Account: nothing more is deleted, nothing of it is written', () async {
      late Future<void> removed;
      a.onPurge = (n) async {
        if (n == 1) {
          removed = engine.removeAccount('a', () => getIt<MailStore>().removeAccount('a', at: h.clock.now()));
        }
      };
      expect(await engine.emptyTrash('a'), isFalse);
      await removed;
      expect(a.purgeCalls, hasLength(1));
      expect([
        for (final id in ['1', '2', '3', '4', '5']) a.has(id),
      ], everyElement(isTrue));
      expect(await db.select(db.messages).get(), isEmpty);
    });

    test('by a page that hid a message: what is still there is told', () async {
      var n = 0;
      a.onPurge = (_) async {
        // Out of the Cestino as its batch looks, back right after.
        if (++n == 1) a.changeElsewhere('1', placementAttribute, Placement.archive);
        if (n == 2) a.changeElsewhere('1', placementAttribute, Placement.trash);
      };
      expect(await engine.emptyTrash('a'), isFalse);
      expect(a.has('1'), isTrue);
    });
  });

  group('here', () {
    test('bodies, search and voci of a deleted message go with it', () async {
      await engine.fetchBody('a', '1');
      a.failSetRead = true;
      await engine.act('a', ['1'], const MarkRead());
      expect(await engine.emptyTrash('a'), isTrue);
      expect(await db.bodiesDao.has('a', '1'), isFalse);
      expect(await SearchStore(db).watchLocal(parseSearchQuery('oggetto').inLabel(trashLabelId)).first, isEmpty);
      expect(await queued(), isEmpty);
      expect(await (db.select(db.messageLabels)..where((t) => t.messageId.equals('1'))).get(), isEmpty);
    });

    test('a message deleted under the id a move gave it goes under its older one too (IMAP)', () async {
      a.idsChange = true;
      await engine.act('a', ['i'], const Delete());
      a
        ..removeRemotely('i', signal: false)
        ..deliver(msg('moved', messageId: '<i@example.com>', labelIds: _trashed), signal: false)
        // No sync between the deletion and the look.
        ..hold = Completer();
      expect(await engine.emptyTrash('a'), isTrue);
      expect(await here('i'), isFalse);
      a.hold!.complete();
    });

    test('a Ripristina queued under an older id keeps the message under its new one (IMAP)', () async {
      a.idsChange = true;
      await engine.act('a', ['1'], const Restore(), hold: _hold);
      a
        ..removeRemotely('1', signal: false)
        ..deliver(msg('moved', messageId: '<1@example.com>', labelIds: _trashed), signal: false);
      expect(await engine.emptyTrash('a'), isFalse);
      expect(a.has('moved'), isTrue);
    });

    test('a sync in the middle brings nothing back, and the cursor goes on', () async {
      late Future<void> sync;
      a.onPurge = (n) async {
        if (n == 1) sync = engine.syncAll();
      };
      final syncs = a.syncCalls;
      expect(await engine.emptyTrash('a'), isTrue);
      await sync;
      await pumpEventQueue();
      expect(a.syncCalls, greaterThan(syncs));
      expect(await list(trashLabelId), isEmpty);
      a.deliver(msg('n'), signal: false);
      await engine.syncAll();
      expect(await list(inboxLabelId), unorderedEquals(['i', 'n']));
      expect(a.initialSyncs, 1, reason: 'never started over');
    });
  });

  group('one at a time', () {
    test('asked twice it runs once, and both know how it went', () async {
      final both = [engine.emptyTrash('a'), engine.emptyTrash('a')];
      expect(await Future.wait(both), [true, true]);
      expect(a.purgeCalls, hasLength(3));
    });

    test('the Accounts being emptied are known while it runs, to who looks late too', () async {
      final hold = Completer<void>();
      a.onPurge = (_) => hold.future;
      expect(await engine.watchEmptyingTrash().first, isEmpty);
      final done = engine.emptyTrash('a');
      await pumpEventQueue();
      expect(await engine.watchEmptyingTrash().first, {'a'});
      hold.complete();
      await done;
      expect(await engine.watchEmptyingTrash().first, isEmpty);
    });
  });
}

/// The Message-IDs cannot be read.
class _Unreadable(super._db) extends MailStore {
  @override
  Future<String?> rfcMessageId(String accountId, String id) async => throw StateError('unreadable');
}
