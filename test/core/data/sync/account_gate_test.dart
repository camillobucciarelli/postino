import 'package:flutter_test/flutter_test.dart';
import 'package:get_it/get_it.dart';
import 'package:postino/core/data/mail_store.dart';
import 'package:postino/core/data/sync/account_gate.dart';
import 'package:postino/core/data/sync_engine.dart';
import 'package:postino/core/domain/account.dart';
import 'package:postino/core/domain/inbox_repository.dart';
import 'package:postino/core/domain/mail_action.dart';
import 'package:postino/main.dart';

import '../../../support/fake_mail_provider.dart';
import '../../../support/harness.dart';

void main() {
  late Harness h;
  late FakeMailProvider a;

  Future<List<String>> inbox() async =>
      [for (final e in await getIt<InboxRepository>().watchUnifiedInbox().first) '${e.account.id}:${e.message.id}']
        ..sort();

  setUp(() async {
    h = await Harness.create();
    a = (await h.addAccount('a'))
      ..deliver(msg('1'))
      ..deliver(msg('2'));
    (await h.addAccount('b')).deliver(msg('1'));
    await GetIt.I<SyncEngine>().syncAll();
  });

  test('a rate-limited sync is retried on the next poll, even with the change signal up', () async {
    final engine = GetIt.I<SyncEngine>()..start();
    addTearDown(engine.stop);
    await pumpEventQueue();
    a
      ..rateLimit()
      ..deliver(msg('3')); // change signal -> sync -> RateLimitFailure
    await pumpEventQueue();
    expect(await inbox(), isNot(contains('a:3')));

    a.rateLimit(on: false);
    h.clock.advance(pollEvery);
    await pumpEventQueue();
    expect(await inbox(), contains('a:3'));
  });

  test('a block with retryAfter pauses polls and signals until then', () async {
    final engine = GetIt.I<SyncEngine>()..start();
    addTearDown(engine.stop);
    await pumpEventQueue();
    final until = h.clock.now().add(const Duration(minutes: 5));
    a
      ..rateLimit(retryAfter: until)
      ..deliver(msg('3')); // signal -> sync -> RateLimitFailure with retryAfter
    await pumpEventQueue();
    final syncs = a.initialSyncs;

    a
      ..rateLimit(on: false)
      ..deliver(msg('4')); // signal while paused: skipped
    h.clock.advance(pollEvery); // poll while paused: skipped
    await pumpEventQueue();
    expect(await inbox(), isNot(contains('a:3')));
    expect(a.initialSyncs, syncs);

    h.clock.advance(const Duration(minutes: 5));
    await pumpEventQueue();
    expect(await inbox(), containsAll(['a:3', 'a:4']));
  });

  group('the queue of an Account goes to the Provider only while it is attivo', () {
    Future<List<MailAction>> replayedAfter(AccountStatus status) async {
      final engine = GetIt.I<SyncEngine>();
      a.goOffline();
      await engine.act('a', ['1'], const Star());
      a.goOnline();
      await getIt<MailStore>().setStatus('a', status);
      await engine.replayActions('a');
      return [for (final c in a.actionCalls) c.$2];
    }

    test('attivo: the queued Azione is sent', () async {
      expect(await replayedAfter(AccountStatus.attivo), [const Star()]);
    });

    test('Da ricollegare: it waits for the reconnection', () async {
      expect(await replayedAfter(AccountStatus.daRicollegare), isEmpty);
    });
  });

  group('on its own', () {
    late AccountGate gate;
    setUp(() => gate = AccountGate(GetIt.I<MailStore>(), h.clock));
    DateTime after(Duration d) => h.clock.now().add(d);

    test('active is the Account only with no pause, no removal and no reconnection to wait for', () async {
      expect((await gate.active('a'))?.id, 'a');
      expect(await gate.active('sconosciuto'), isNull);

      gate.pause('a', after(const Duration(minutes: 1)));
      expect(await gate.active('a'), isNull);
      expect((await gate.active('b'))?.id, 'b', reason: 'the pause is of one Account');

      gate.removalStarted('b');
      expect(await gate.active('b'), isNull);

      gate.removalFailed('b');
      await GetIt.I<MailStore>().setStatus('b', AccountStatus.daRicollegare);
      expect(await gate.active('b'), isNull);
    });

    test('a pause holds until its end, excluded, and is then forgotten', () {
      final until = after(const Duration(minutes: 1));
      gate.pause('a', until);
      h.clock.advance(const Duration(seconds: 59));
      expect(gate.paused('a'), isTrue);
      expect(gate.pausedUntil('a'), until);

      h.clock.advance(const Duration(seconds: 1));
      expect(gate.paused('a'), isFalse);
      expect(gate.pausedUntil('a'), isNull);
    });

    test('with no end given the pauses double from a minute up to 15, and start again after a good sync (#394)', () {
      final waits = [for (var i = 0; i < 6; i++) gate.rateLimited('a', null).difference(h.clock.now()).inMinutes];
      expect(waits, [1, 2, 4, 8, 15, 15]);
      expect(gate.paused('a'), isTrue);

      gate.resetBackoff('a');
      expect(gate.rateLimited('a', null), after(const Duration(minutes: 1)));
    });

    test('an end given by the Provider is the pause, and does not count for the doubling', () {
      final until = after(const Duration(hours: 1));
      expect(gate.rateLimited('a', until), until);
      expect(gate.pausedUntil('a'), until);
      expect(gate.rateLimited('a', null), after(const Duration(minutes: 1)));
    });

    test('a removal that fails gives the Account back', () {
      gate.removalStarted('a');
      expect((gate.removed('a'), gate.removalRunning('a')), (true, true));
      gate.removalFailed('a');
      expect((gate.removed('a'), gate.removalRunning('a')), (false, false));
    });

    test('a removal done still blocks the Account, until it is listed again: then it starts afresh', () {
      gate
        ..rateLimited('a', null)
        ..removalStarted('a')
        ..removalDone('a');
      expect(gate.removed('a'), isTrue);
      expect(gate.pausedUntil('a'), isNull);

      expect(gate.removalRunning('a'), isFalse);
      expect(gate.removed('a'), isFalse);
      expect(gate.rateLimited('a', null), after(const Duration(minutes: 1)), reason: 'the old backoff is gone');
    });
  });
}
