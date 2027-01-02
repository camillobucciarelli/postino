// Svuota Cestino on Graph (#378): JSON batches of permanentDelete, each answer on its own.
import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:postino/core/domain/message.dart';
import 'package:postino/core/domain/result.dart';
import 'package:postino/core/domain/trash_purge.dart';

import '../../../support/fake_mail_provider.dart' show msg;
import '../../../support/gmail_recorded.dart' show okValue;
import '../../../support/graph_harness.dart';

void main() {
  late GraphHarness h;
  Future<Set<String>> all(Set<String> ids) async => ids;
  Future<Set<String>> trash() async => okValue(await h.provider.trash()).keys.toSet();
  Map<String, Object?> answer(int status, {String? retryAfter}) => {
    'status': status,
    if (retryAfter != null) 'headers': {'Retry-After': retryAfter},
  };

  setUp(() {
    h = GraphHarness();
    for (final id in ['a', 'b', 'c']) {
      h.deliver(msg(id, labelIds: const [trashLabelId]));
    }
  });

  test('one batch, at most twenty at a time, right after the read of the folder', () async {
    expect(h.provider.purgeBatch, 20);
    expect(await h.provider.purgeTrash({'a', 'b'}, confirm: all), const TrashPurge(deleted: {'a', 'b'}));
    expect(h.batches, hasLength(1));
    expect(h.requests.last.url.path, r'/v1.0/$batch');
    expect(await trash(), {'c'});
  });

  test('one refused does not hide what the others did', () async {
    h.batchAnswer = (url) => url.contains('/b/') ? answer(500) : null;
    final done = await h.provider.purgeTrash({'a', 'b', 'c'}, confirm: all);
    expect(done.deleted, {'a', 'c'});
    expect(done.failure, isA<UnexpectedFailure>());
    expect(await trash(), {'b'});
  });

  test('one throttled is tried once more after its wait; restored in the wait, it is spared', () async {
    h.batchAnswer = (url) {
      if (h.batches.length > 1 || url.contains('/a/')) return null;
      if (url.contains('/b/')) h.deliver(msg('b'));
      return answer(429, retryAfter: '7');
    };
    final done = await h.provider.purgeTrash({'a', 'b', 'c'}, confirm: all);
    expect(done, const TrashPurge(deleted: {'a', 'c'}));
    expect(h.sleeps, [const Duration(seconds: 7)]);
    expect((await h.current('b')).labelIds, contains(inboxLabelId));
  });

  test('throttled twice: a rate limit with its end, and what went is told', () async {
    h.batchAnswer = (url) => url.contains('/a/') ? null : answer(429, retryAfter: '30');
    final done = await h.provider.purgeTrash({'a', 'b'}, confirm: all);
    expect(done.deleted, {'a'});
    expect(
      done.failure,
      isA<RateLimitFailure>().having(
        (f) => f.retryAfter,
        'retryAfter',
        GraphHarness.now.add(const Duration(seconds: 30)),
      ),
    );
    expect(h.batches, hasLength(2));
  });

  test('a mailbox without permanentDelete: the ordinary DELETE, in a batch too', () async {
    h.purgeSupported = false;
    expect(await h.provider.purgeTrash({'a', 'b'}, confirm: all), const TrashPurge(deleted: {'a', 'b'}));
    expect(await trash(), {'c'});
    expect(h.batches, hasLength(2));
  });

  test('without permanentDelete the folder is read again before the DELETE: one restored since is spared', () async {
    h
      ..purgeSupported = false
      ..batchAnswer = (url) {
        if (url.endsWith('/b/permanentDelete')) h.deliver(msg('b'));
        return null;
      };
    expect(await h.provider.purgeTrash({'a', 'b'}, confirm: all), const TrashPurge(deleted: {'a'}));
    expect((await h.current('b')).labelIds, contains(inboxLabelId));
  });

  test('the ordinary DELETE of one gone since the read (404): deleted', () async {
    h
      ..purgeSupported = false
      ..batchAnswer = (url) => url.endsWith('/messages/a') ? answer(404) : null;
    expect(await h.provider.purgeTrash({'a', 'b'}, confirm: all), const TrashPurge(deleted: {'a', 'b'}));
  });

  test('a request of the batch with no answer: not deleted, and a failure', () async {
    h.batchAnswer = (url) => url.contains('/b/') ? {...answer(204), 'id': '9'} : null;
    final done = await h.provider.purgeTrash({'a', 'b'}, confirm: all);
    expect(done.deleted, {'a'});
    expect(done.failure, isA<UnexpectedFailure>());
  });

  for (final (answers, failure) in [
    ([500, 429, 401], isA<AuthFailure>()),
    ([401, 429, 500], isA<AuthFailure>()),
    ([500, 429, 500], isA<RateLimitFailure>()),
  ]) {
    test('several failures ($answers): the one to act on is told', () async {
      h.batchAnswer = (url) => answer(answers['abc'.indexOf(url.split('/')[3])], retryAfter: '5');
      final done = await h.provider.purgeTrash({'a', 'b', 'c'}, confirm: all);
      expect(done.failure, failure);
      expect(done.deleted, isEmpty);
    });
  }

  test('every page is read, and the check stops at the one with the last message looked for', () async {
    h.trashPage = 1;
    expect(await trash(), {'a', 'b', 'c'});
    expect(h.requests.where((r) => r.url.path.endsWith('/deleteditems/messages')), hasLength(3));
    h.requests.clear();
    expect(await h.provider.purgeTrash({'a', 'b'}, confirm: all), const TrashPurge(deleted: {'a', 'b'}));
    expect(h.requests.where((r) => r.url.path.endsWith('/deleteditems/messages')), hasLength(2));
  });

  group('with the requests of a sync waiting for a slot', () {
    const waiting = 60;

    /// Runs [call] behind them; where the requests [mine] are in the order they all went.
    Future<List<int>> order(Future<void> Function() call, bool Function(String path) mine) async {
      h.hold = Completer();
      final sync = [for (var i = 0; i < waiting; i++) h.provider.fetchBody('c')];
      await pumpEventQueue();
      final done = call();
      await pumpEventQueue();
      expect(h.requests, hasLength(4));
      h.hold!.complete();
      await Future.wait<Object?>([...sync, done]);
      return [
        for (final (i, r) in h.requests.indexed)
          if (mine(r.url.path)) i,
      ];
    }

    bool page(String path) => path.endsWith('/deleteditems/messages');

    test('the list goes before them, its later pages too', () async {
      h.trashPage = 1;
      final at = await order(() async => expect(await trash(), {'a', 'b', 'c'}), page);
      expect(at, hasLength(3));
      expect(at.first, 4);
      expect(at.last, lessThan(waiting ~/ 2));
    });

    test('a batch that deletes goes before them, right after its check', () async {
      final at = await order(
        () async => expect((await h.provider.purgeTrash({'a', 'b'}, confirm: all)).deleted, {'a', 'b'}),
        (path) => page(path) || path.endsWith(r'/$batch'),
      );
      expect(at, hasLength(2));
      expect(at.first, 4);
      expect(at.last, lessThan(waiting ~/ 2));
    });
  });

  test('one gone between the read and the delete is no failure, and is not said to be deleted', () async {
    final done = await h.provider.purgeTrash(
      {'a', 'b'},
      confirm: (ids) async {
        h.removeRemotely('a');
        return ids;
      },
    );
    expect(done, const TrashPurge(deleted: {'b'}));
  });
}
