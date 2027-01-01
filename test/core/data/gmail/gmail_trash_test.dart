// Svuota Cestino on Gmail (#378): the requests, and what a quota hit does. batchDelete deletes whatever it is given.
import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:postino/core/data/gmail/gmail_provider.dart';
import 'package:postino/core/domain/result.dart';
import 'package:postino/core/domain/trash_purge.dart';

import '../../../support/fake_platform.dart';
import '../../../support/gmail_recorded.dart';

void main() {
  late Set<String> trash;
  late List<http.Request> requests;
  late List<Duration> sleeps;

  /// What `batchDelete` answers, the n-th time (from 1).
  late http.Response Function(int n) onDelete;
  late GmailProvider provider;

  Iterable<http.Request> deletes() => requests.where((r) => r.url.path.endsWith('/batchDelete'));
  Iterable<http.Request> lists() => requests.where((r) => r.url.path.endsWith('/messages'));
  Future<Set<String>> all(Set<String> ids) async => ids;

  final quota = gmailJson({
    'error': {
      'code': 403,
      'errors': [
        {'reason': 'userRateLimitExceeded'},
      ],
    },
  }, 403);

  setUp(() {
    trash = {'a', 'b', 'c'};
    requests = [];
    sleeps = [];
    onDelete = (_) => http.Response('', 204);
    provider = GmailProvider(
      gmailAccount,
      gmailKeychain(),
      MockClient((r) async {
        requests.add(r);
        if (r.url.path.endsWith('/batchDelete')) return onDelete(deletes().length);
        final from = int.parse(r.url.queryParameters['pageToken'] ?? '0');
        return gmailJson({
          'messages': [
            for (final id in trash.skip(from).take(2)) {'id': id, 'threadId': 't'},
          ],
          if (from + 2 < trash.length) 'nextPageToken': '${from + 2}',
        });
      }),
      FakeClock(gmailNow),
      client: gmailTestClient,
      sleep: (d) async => sleeps.add(d),
    );
  });

  test('the list asks for TRASH alone, with no window, 500 a page, to the last page', () async {
    expect(okValue(await provider.trash()), {'a': null, 'b': null, 'c': null});
    expect(requests, hasLength(2));
    for (final r in requests) {
      expect(r.url.queryParameters['labelIds'], 'TRASH');
      expect(r.url.queryParameters['includeSpamTrash'], 'true');
      expect(r.url.queryParameters['maxResults'], '500');
      expect(r.url.queryParameters, isNot(contains('q')));
    }
  });

  test(
    'a batch stays under the 1000 ids batchDelete takes',
    () => expect(provider.purgeBatch, lessThanOrEqualTo(1000)),
  );

  test('one batchDelete, right after the list, of what is still there', () async {
    trash.remove('b');
    expect(await provider.purgeTrash({'a', 'b'}, confirm: all), const TrashPurge(deleted: {'a'}));
    expect(requests.last, deletes().single);
    expect(jsonDecode(deletes().single.body), {
      'ids': ['a'],
    });
  });

  test('the list stops at the page with the last one looked for', () async {
    await provider.purgeTrash({'a', 'b'}, confirm: all);
    expect(lists(), hasLength(1));
  });

  test('nothing left there: no delete at all', () async {
    trash.clear();
    expect(await provider.purgeTrash({'a'}, confirm: all), const TrashPurge());
    expect(deletes(), isEmpty);
  });

  test('over the quota it waits, then reads the Cestino and asks again: one restored in the wait is spared', () async {
    var asked = 0;
    onDelete = (n) {
      if (n > 1) return http.Response('', 204);
      trash.remove('b');
      return quota;
    };
    final done = await provider.purgeTrash(
      {'a', 'b'},
      confirm: (ids) async {
        asked++;
        return ids;
      },
    );
    expect(done, const TrashPurge(deleted: {'a'}));
    expect(asked, 2);
    expect(sleeps, hasLength(1));
    expect(jsonDecode(deletes().last.body), {
      'ids': ['a'],
    });
  });

  test('over the quota again and again: a rate limit, nothing deleted', () async {
    onDelete = (_) => quota;
    final done = await provider.purgeTrash({'a'}, confirm: all);
    expect(done.failure, isA<RateLimitFailure>());
    expect(done.deleted, isEmpty);
    expect(deletes(), hasLength(4));
  });

  test('with an end given the Account waits for it: not tried again here', () async {
    onDelete = (_) => http.Response(quota.body, 429, headers: {'retry-after': '60'});
    final done = await provider.purgeTrash({'a'}, confirm: all);
    expect(
      done.failure,
      isA<RateLimitFailure>().having((f) => f.retryAfter, 'retryAfter', gmailNow.add(const Duration(minutes: 1))),
    );
    expect(deletes(), hasLength(1));
  });

  test('a delete with no answer is not sent again, and says nothing was deleted', () async {
    onDelete = (_) => throw http.ClientException('reset');
    final done = await provider.purgeTrash({'a'}, confirm: all);
    expect(done.failure, isA<OfflineFailure>());
    expect(done.deleted, isEmpty);
    expect(deletes(), hasLength(1));
  });
}
