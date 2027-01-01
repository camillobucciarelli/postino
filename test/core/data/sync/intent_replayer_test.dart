// The replay of the offline queue (ADR 0008), on its own: what leaves the queue, what stays, when it stops.
import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:get_it/get_it.dart';
import 'package:postino/core/data/daos/outbox_dao.dart';
import 'package:postino/core/data/mail_store.dart';
import 'package:postino/core/data/sync/intent_replayer.dart';
import 'package:postino/core/data/sync_engine.dart';
import 'package:postino/core/domain/conflict.dart';
import 'package:postino/core/domain/inbox_repository.dart';
import 'package:postino/core/domain/mail_action.dart';
import 'package:postino/core/domain/message.dart';
import 'package:postino/core/domain/outbox_repository.dart';
import 'package:postino/core/domain/result.dart';

import '../../../support/fake_mail_provider.dart';
import '../../../support/harness.dart';

OutgoingMessage _draft(String id, {String body = '<p>Ciao</p>'}) =>
    OutgoingMessage(messageId: id, from: 'a@example.com', to: const ['b@example.com'], subject: 's', body: body);

void main() {
  late Harness h;
  late FakeMailProvider a;
  late OutboxRepository outbox;
  late IntentReplayer replayer;
  late List<(String, DateTime)> pauses;
  late bool online;
  late bool removed;

  /// The Azioni still waiting to go, by message.
  Future<List<(String, MailAction)>> queued() async => [
    for (final q in await GetIt.I<MailStore>().pendingActions('a', h.clock.now())) (q.messageId, q.action),
  ];

  /// What the user does while the Provider is out of reach: it stays in the queue.
  Future<void> actOffline(List<String> ids, MailAction action) async {
    a.goOffline();
    await GetIt.I<SyncEngine>().act('a', ids, action);
    a.goOnline();
  }

  /// A replayer with nothing in memory, as after a restart.
  IntentReplayer newReplayer() => IntentReplayer(
    GetIt.I<MailStore>(),
    outbox,
    h.clock,
    h.errorLog,
    pause: (id, until) => pauses.add((id, until)),
    online: () => online,
    removed: (_) => removed,
  );

  setUp(() async {
    h = await Harness.create();
    a = (await h.addAccount('a'))
      ..deliver(msg('1'))
      ..deliver(msg('2'));
    await GetIt.I<SyncEngine>().syncAll();
    outbox = GetIt.I<OutboxRepository>();
    pauses = [];
    online = true;
    removed = false;
    replayer = newReplayer();
  });

  group('Azioni', () {
    test('an Account being removed sends nothing, and does not read as paused', () async {
      await actOffline(['1'], const Star());
      removed = true;
      expect(await replayer.replayActions('a', a), isFalse);
      expect(a.actionCalls, isEmpty);
    });

    test('the same queue goes out when the Account is not being removed, and is then empty', () async {
      await actOffline(['1'], const Star());
      expect(await replayer.replayActions('a', a), isFalse);
      expect([for (final c in a.actionCalls) c.$2], [const Star()]);
      expect(await queued(), isEmpty);
    });

    test('one the Provider had already leaves the queue too', () async {
      await actOffline(['1'], const Star());
      a.changeElsewhere('1', const Star().attribute, true);
      await replayer.replayActions('a', a);
      expect(await queued(), isEmpty);
    });

    test('one for a message gone leaves the queue, with no Conflitto', () async {
      await actOffline(['1'], const Star());
      a.removeRemotely('1');
      await replayer.replayActions('a', a);
      expect(await queued(), isEmpty);
      expect(await GetIt.I<InboxRepository>().watchConflicts().first, isEmpty);
    });

    test('a passing failure stops at once: the rest is not tried and all stays queued', () async {
      const label = ApplyLabel('Label_12');
      await actOffline(['1', '2'], label);
      a.setLabelFailure = const OfflineFailure();
      expect(await replayer.replayActions('a', a), isFalse);
      expect(a.labelCalls, hasLength(1));
      expect(await queued(), unorderedEquals([('1', label), ('2', label)]));
      expect(pauses, isEmpty);
    });

    test('a refusal is logged and dropped, and the next one still goes', () async {
      await actOffline(['1', '2'], const ApplyLabel('Label_12'));
      a.setLabelFailure = const RejectedFailure('Etichetta sparita');
      expect(await replayer.replayActions('a', a), isFalse);
      expect(a.labelCalls, hasLength(2));
      expect(await queued(), isEmpty);
      expect(await h.errorLog.read(), contains('[action replay a] RejectedFailure(Etichetta sparita)'));
    });

    test('a rate limit with an end pauses the Account until then, and the Bozze wait too', () async {
      await actOffline(['1'], const ApplyLabel('Label_12'));
      await outbox.saveDraft('a', _draft('<d@example.com>'), updatedAt: 0);
      final until = h.clock.now().add(const Duration(minutes: 5));
      a.setLabelFailure = RateLimitFailure(retryAfter: until);
      await replayer.replay('a', a, flush: true);
      expect(pauses, [('a', until)]);
      expect(a.draftCalls, isEmpty);
      expect(await queued(), hasLength(1));
    });

    test('a rate limit with no end pauses nothing: the Bozze go', () async {
      await actOffline(['1'], const ApplyLabel('Label_12'));
      await outbox.saveDraft('a', _draft('<d@example.com>'), updatedAt: 0);
      a.setLabelFailure = const RateLimitFailure();
      await replayer.replay('a', a);
      expect(pauses, isEmpty);
      expect(a.draftCalls, [('<d@example.com>', true)]);
    });
  });

  // The Elimina before it, in the same voce, may have arrived with its answer lost, and the message been restored
  // since.
  group('Elimina definitivamente over an Elimina never confirmed (#378)', () {
    setUp(() => actOffline(['1'], const Delete()));

    test('whose try reached the Provider: restored elsewhere since, it goes to the Cestino and no further', () async {
      a.loseAnswer = true;
      await replayer.replayActions('a', a);
      a.changeElsewhere('1', placementAttribute, Placement.inbox);
      await actOffline(['1'], const DeletePermanently());
      await replayer.replayActions('a', a);
      expect(valueOf(a.message('1'), placementAttribute), Placement.trash);
      expect(
        [for (final e in await GetIt.I<InboxRepository>().watchMessages('a', trashLabelId).first) e.message.id],
        ['1'],
      );
      expect(await queued(), isEmpty);
    });

    test('the same, the app killed before the answer', () async {
      a.loseAnswer = true;
      await replayer.replayActions('a', a);
      a.changeElsewhere('1', placementAttribute, Placement.inbox);
      replayer = newReplayer();
      await actOffline(['1'], const DeletePermanently());
      await replayer.replayActions('a', a);
      expect(valueOf(a.message('1'), placementAttribute), Placement.trash);
      expect(await queued(), isEmpty);
    });

    test('whose try reached nobody: deleted', () async {
      a.goOffline();
      online = false;
      await replayer.replayActions('a', a);
      a.goOnline();
      online = true;
      await actOffline(['1'], const DeletePermanently());
      await replayer.replayActions('a', a);
      expect(a.has('1'), isFalse);
      expect(await queued(), isEmpty);
    });

    test('a failure between the two steps: the next replay ends it, from the Cestino', () async {
      await actOffline(['1'], const DeletePermanently());
      a.loseAnswer = true;
      await replayer.replayActions('a', a);
      expect(valueOf(a.message('1'), placementAttribute), Placement.trash);
      await replayer.replayActions('a', a);
      expect(a.has('1'), isFalse);
      expect(await queued(), isEmpty);
    });
  });

  // Once a write of the voce may have arrived, the message may have been restored since: only an ordinary Elimina goes,
  // and no retry of it may end as the deletion the user confirmed before.
  group('Elimina definitivamente in doubt (#378)', () {
    Future<List<String>> shown(String view) async => [
      for (final e in await GetIt.I<InboxRepository>().watchMessages('a', view).first) e.message.id,
    ];
    Future<List<Conflict>> conflicts() => GetIt.I<InboxRepository>().watchConflicts().first;

    /// An Elimina whose answer was lost, the message restored elsewhere since, then Elimina definitivamente here.
    Future<void> lostThenRestored() async {
      await actOffline(['1'], const Delete());
      a.loseAnswer = true;
      await replayer.replayActions('a', a);
      a.changeElsewhere('1', placementAttribute, Placement.inbox);
      await actOffline(['1'], const DeletePermanently());
    }

    /// The Archivia of message 1 in Conflitto: the Provider has it in Posticipati.
    Future<void> conflictOnArchive() async {
      await actOffline(['1'], const Archive());
      a.changeElsewhere('1', placementAttribute, Placement.snoozed);
      await replayer.replayActions('a', a);
      expect(await conflicts(), hasLength(1));
    }

    /// The message is in the Cestino, there and here, with nothing left to send however often the queue goes.
    Future<void> onlyInTrash() async {
      for (var i = 0; i < 2; i++) {
        await replayer.replayActions('a', a);
        expect(a.has('1'), isTrue);
      }
      expect(valueOf(a.message('1'), placementAttribute), Placement.trash);
      expect(await shown(trashLabelId), ['1']);
      expect(await queued(), isEmpty);
      expect(await conflicts(), isEmpty);
    }

    test('the answer of its Elimina lost too: shown in the Cestino at once, and no retry deletes it', () async {
      await lostThenRestored();
      a.loseAnswer = true;
      await replayer.replayActions('a', a);
      expect(await queued(), [('1', const Delete())]);
      expect(await shown(trashLabelId), ['1']);
      await onlyInTrash();
    });

    test('the app killed once its Elimina arrived, before anything is saved here', () async {
      await lostThenRestored();
      a.killed = true;
      await expectLater(replayer.replayActions('a', a), throwsStateError);
      expect(valueOf(a.message('1'), placementAttribute), Placement.trash);
      replayer = newReplayer();
      await onlyInTrash();
    });

    test('a forced voce, which expects nothing, with the answer lost', () async {
      await conflictOnArchive();
      a.goOffline();
      await GetIt.I<SyncEngine>().resolveConflict((await conflicts()).single, keepMine: true);
      a.goOnline();
      await actOffline(['1'], const Delete());
      await actOffline(['1'], const DeletePermanently());
      a.loseAnswer = true;
      await replayer.replayActions('a', a);
      await onlyInTrash();
    });

    test('its Elimina refused: shown where the Provider has it', () async {
      await lostThenRestored();
      a.deleteFailure = const RejectedFailure('no');
      await replayer.replayActions('a', a);
      expect(await queued(), isEmpty);
      expect(await shown(inboxLabelId), contains('1'));
      expect(await shown(trashLabelId), isEmpty);
    });

    test('the same over a Conflitto: it does not come back', () async {
      await conflictOnArchive();
      await actOffline(['1'], const Delete());
      a.loseAnswer = true;
      await replayer.replayActions('a', a);
      a.changeElsewhere('1', placementAttribute, Placement.inbox);
      await actOffline(['1'], const DeletePermanently());
      a.deleteFailure = const RejectedFailure('no');
      await replayer.replayActions('a', a);
      expect(await queued(), isEmpty);
      expect(await conflicts(), isEmpty);
      expect(await shown(inboxLabelId), contains('1'));
    });

    test('its Elimina rate limited: the Account waits, and then only the Elimina goes', () async {
      await lostThenRestored();
      final until = h.clock.now().add(const Duration(minutes: 5));
      a.deleteFailure = RateLimitFailure(retryAfter: until);
      expect(await replayer.replayActions('a', a), isTrue);
      expect(pauses, [('a', until)]);
      expect(await queued(), [('1', const Delete())]);
      expect(valueOf(a.message('1'), placementAttribute), Placement.inbox);
      a.deleteFailure = null;
      await onlyInTrash();
    });

    test('confirmed again, it is deleted', () async {
      await lostThenRestored();
      await replayer.replayActions('a', a);
      await onlyInTrash();
      await actOffline(['1'], const DeletePermanently());
      await replayer.replayActions('a', a);
      expect(a.has('1'), isFalse);
      expect(await shown(trashLabelId), isEmpty);
    });

    test('confirmed again while the answer of its Elimina is missing: deleted from the Cestino', () async {
      await lostThenRestored();
      a.loseAnswer = true;
      await replayer.replayActions('a', a);
      await actOffline(['1'], const DeletePermanently());
      await replayer.replayActions('a', a);
      expect(a.has('1'), isFalse);
      expect(await queued(), isEmpty);
    });

    test('with no doubt, its Elimina unanswered and the message restored since: never deleted', () async {
      await actOffline(['1'], const Delete());
      await actOffline(['1'], const DeletePermanently());
      a.loseAnswer = true;
      await replayer.replayActions('a', a);
      a
        ..changeElsewhere('1', placementAttribute, Placement.inbox)
        ..loseAnswer = true;
      await replayer.replayActions('a', a);
      await onlyInTrash();
    });

    test('with no doubt, the deletion failed after its Elimina and the message restored since: left there', () async {
      await actOffline(['1'], const Delete());
      await actOffline(['1'], const DeletePermanently());
      a.purgeFailure = const OfflineFailure();
      await replayer.replayActions('a', a);
      expect(valueOf(a.message('1'), placementAttribute), Placement.trash);
      a
        ..purgeFailure = null
        ..changeElsewhere('1', placementAttribute, Placement.inbox);
      await replayer.replayActions('a', a);
      expect(valueOf(a.message('1'), placementAttribute), Placement.inbox);
      expect(await shown(inboxLabelId), contains('1'));
      expect(await queued(), isEmpty);
    });
  });

  // A Posticipa back in the posta in arrivo is two Azioni: Ripristina and da leggere. One found already done is
  // another device's, and then da leggere must not go; unless it is ours and only its answer was lost.
  group('a Posticipa brought back here (#443), already back on the Provider', () {
    setUp(() async {
      a.deliver(msg('1', isRead: true));
      final engine = GetIt.I<SyncEngine>();
      await engine.syncAll();
      await engine.act('a', ['1'], Snooze(h.clock.now().add(const Duration(hours: 1))));
      a.goOffline();
      h.clock.advance(const Duration(hours: 1));
      await engine.syncAll();
      a.goOnline();
      expect(await queued(), hasLength(2), reason: 'Ripristina and da leggere wait for the network');
    });

    /// Another device brings it back first, where the user has read it.
    void backElsewhere() => a.changeElsewhere('1', placementAttribute, Placement.inbox);

    test('by another device: it stays read', () async {
      backElsewhere();
      await replayer.replayActions('a', a);
      expect(a.message('1').isRead, isTrue);
      expect(await queued(), isEmpty);
    });

    test('by a call of ours whose answer was lost: it is da leggere', () async {
      a.loseAnswer = true;
      await replayer.replayActions('a', a);
      expect(valueOf(a.message('1'), placementAttribute), Placement.inbox, reason: 'the lost answer was a yes');
      await replayer.replayActions('a', a);
      expect(a.message('1').isRead, isFalse);
      expect(await queued(), isEmpty);
    });

    test('by ours, with a try while the network was down in between: still ours', () async {
      a.loseAnswer = true;
      await replayer.replayActions('a', a);
      a.goOffline();
      online = false;
      await replayer.replayActions('a', a);
      a.goOnline();
      online = true;
      await replayer.replayActions('a', a);
      expect(a.message('1').isRead, isFalse);
    });

    test('by another device, after a try of ours with the network down, which reached nobody: it stays read', () async {
      a.goOffline();
      online = false;
      await replayer.replayActions('a', a);
      a.goOnline();
      online = true;
      backElsewhere();
      await replayer.replayActions('a', a);
      expect(a.message('1').isRead, isTrue);
    });
  });

  group('Bozze', () {
    const id = '<d@example.com>';
    Future<void> save({String body = '<p>Ciao</p>'}) =>
        outbox.saveDraft('a', _draft(id, body: body), updatedAt: h.clock.now().millisecondsSinceEpoch);
    Future<void> queueSend() =>
        outbox.enqueueOutgoing('a', _draft(id), version: 1, raw: '', sendAfter: OutboxDao.preparing);
    Future<List<bool>> pendingAsNew() async => [for (final d in await outbox.pendingDrafts('a')) d.isNew];

    /// Replays with the upload of the Bozza held until [meanwhile] is done.
    Future<void> uploadWhile(Future<void> Function() meanwhile) async {
      a
        ..draftHeld = null
        ..holdDraft = Completer();
      final replay = replayer.replayDrafts('a', a, flush: true);
      await pumpEventQueue();
      expect(a.draftHeld, id, reason: 'the upload is in flight');
      await meanwhile();
      a.holdDraft!.complete();
      await replay;
    }

    test('one just edited waits for the pause in the edits, then goes', () async {
      await save();
      h.clock.advance(draftDebounce - const Duration(milliseconds: 1));
      await replayer.replay('a', a);
      await replayer.replayDrafts('a', a);
      expect(a.draftCalls, isEmpty);

      h.clock.advance(const Duration(milliseconds: 1));
      await replayer.replayDrafts('a', a);
      expect(a.draftCalls, [(id, true)]);
      expect(await pendingAsNew(), isEmpty);
    });

    test('with flush it goes at once', () async {
      await save();
      await replayer.replay('a', a, flush: true);
      expect(a.draftCalls, [(id, true)]);
    });

    test('of an Account being removed: not sent', () async {
      await save();
      removed = true;
      await replayer.replayDrafts('a', a, flush: true);
      expect(a.draftCalls, isEmpty);
    });

    test('its Account removed during the upload: the Bozza stays on the Provider', () async {
      await save();
      await uploadWhile(() async {
        await outbox.removeDraft('a', id);
        removed = true;
      });
      expect(a.drafts, contains(id));
    });

    test('deleted here during the upload: the late one on the Provider goes', () async {
      await save();
      await uploadWhile(() => outbox.removeDraft('a', id));
      expect(a.drafts, isEmpty);
    });

    test(
      'queued to send during the upload: the late one on the Provider goes, and the one here is new again',
      () async {
        await save();
        await uploadWhile(queueSend);
        expect(a.drafts, isEmpty);
        await outbox.cancelOutgoing('a', id, h.clock.now().millisecondsSinceEpoch);
        expect(await pendingAsNew(), [true]);
      },
    );

    test('queued to send while another Bozza uploads: it does not go', () async {
      const other = '<e@example.com>';
      await outbox.saveDraft('a', _draft(id), updatedAt: 1);
      await outbox.saveDraft('a', _draft(other), updatedAt: 2);
      final order = [for (final d in await outbox.pendingDrafts('a')) d.draft.messageId];
      a.holdDraft = Completer();
      final replay = replayer.replayDrafts('a', a);
      await pumpEventQueue();
      await outbox.enqueueOutgoing('a', _draft(order.last), version: 1, raw: '', sendAfter: OutboxDao.preparing);
      a.holdDraft!.complete();
      await replay;
      expect(a.draftCalls, [(order.first, true)]);
    });

    group('edited elsewhere too (#149)', () {
      setUp(() async {
        await save();
        await replayer.replayDrafts('a', a, flush: true);
        await save(body: '<p>Qui</p>');
        a.deliverDraft(_draft(id, body: '<p>Altrove</p>'));
      });
      Future<int> conflicts() async => (await GetIt.I<InboxRepository>().watchDraftConflicts().first).length;

      test('it waits for the choice of the user, and nothing is overwritten', () async {
        await replayer.replayDrafts('a', a, flush: true);
        expect(await conflicts(), 1);
        expect(a.drafts[id]!.body, '<p>Altrove</p>');
      });

      test('but queued to send meanwhile: nothing to choose', () async {
        await uploadWhile(queueSend);
        expect(await conflicts(), 0);
      });
    });

    group('no longer on the Provider', () {
      setUp(() async {
        await save();
        await replayer.replayDrafts('a', a, flush: true);
        await save(body: '<p>Qui</p>');
        a.removeDraftRemotely(id);
      });

      test('sent or deleted elsewhere: the one here goes too', () async {
        await replayer.replayDrafts('a', a, flush: true);
        expect(await outbox.localDraft('a', id), isNull);
      });

      test('but queued to send meanwhile: it stays, as new, for Annulla', () async {
        await uploadWhile(queueSend);
        expect((await outbox.localDraft('a', id))!.draft.body, '<p>Qui</p>');
        await outbox.cancelOutgoing('a', id, h.clock.now().millisecondsSinceEpoch);
        expect(await pendingAsNew(), [true]);
      });
    });

    test('a failure is logged and the Bozza stays for the next replay', () async {
      await save();
      a.saveDraftFailure = const UnexpectedFailure('boom');
      await replayer.replayDrafts('a', a, flush: true);
      expect(await h.errorLog.read(), contains('[draft replay a] UnexpectedFailure(boom)'));
      expect(await pendingAsNew(), [true]);
    });
  });
}
