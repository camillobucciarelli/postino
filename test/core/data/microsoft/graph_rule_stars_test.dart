// The Stella of the Regole of Outlook (#445): a category that the first sync turns into the flag, once.
import 'dart:async';
import 'dart:convert';

import 'package:fake_async/fake_async.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:postino/core/domain/mail_action.dart';
import 'package:postino/core/domain/mail_provider.dart';
import 'package:postino/core/domain/message.dart';
import 'package:postino/core/domain/result.dart';

import '../../../support/fake_mail_provider.dart';
import '../../../support/graph_harness.dart';

void main() {
  late GraphHarness h;
  setUp(() => h = GraphHarness());

  Future<SyncBatch> first() async => (await h.provider.initialSync() as Ok<SyncBatch>).value;
  Future<SyncBatch> next(String cursor) async => (await h.provider.incrementalSync(cursor) as Ok<SyncBatch>).value;
  int patches() => h.requests.where((r) => r.method == 'PATCH').length;

  test('comes with the message, in any folder, and the other categories stay', () async {
    final cursor = (await first()).cursor;
    h
      ..deliver(msg('m1', labelIds: [h.viaggiId]))
      ..categories['m1'] = ['Lavoro', 'Postino: Stella'];
    final batch = await next(cursor);
    expect(batch.messages.single.isStarred, isTrue);
    expect(batch.messages.single.labelIds, [h.viaggiId, starredLabelId]);
    expect(h.categories['m1'], ['Lavoro']);
    expect(patches(), 1);
    final patch = h.requests.singleWhere((r) => r.method == 'PATCH');
    expect(patch.headers, contains('if-match'));
    expect((jsonDecode(patch.body) as Map).keys, ['flag', 'categories']);
  });

  test('a search refused never stops the sync: the Stella comes at the next one', () async {
    h
      ..deliver(msg('m1', labelIds: [inboxLabelId]))
      ..categories['m1'] = ['Postino: Stella']
      ..categoriesRefused = true;
    final batch = await first();
    expect(batch.messages.single.isStarred, isFalse);
    h.categoriesRefused = false;
    expect((await next(batch.cursor)).messages.single.isStarred, isTrue);
  });

  test('a search that does not answer holds the mail for 10 seconds, no more', () {
    fakeAsync((time) {
      final slow = GraphHarness()..categoriesGate = Completer<void>().future;
      unawaited(slow.provider.initialSync());
      time.elapse(const Duration(seconds: 9));
      expect(slow.requests, hasLength(1));
      time.elapse(const Duration(seconds: 2));
      // The first of the mail's own.
      expect(slow.requests.last.url.path, endsWith('/mailFolders/delta'));
    });
  });

  test('many at once come over more than one sync', () async {
    for (var i = 0; i < 45; i++) {
      h
        ..deliver(msg('m$i', labelIds: [inboxLabelId]))
        ..categories['m$i'] = ['Postino: Stella'];
    }
    final batch = await first();
    expect(batch.messages.where((m) => m.isStarred), hasLength(40));
    await next(batch.cursor);
    expect(patches(), 45);
    expect(h.categories.values.expand((c) => c), isEmpty);
  });

  test('comes with the first sync too', () async {
    h
      ..deliver(msg('m1', labelIds: [inboxLabelId]))
      ..categories['m1'] = ['Postino: Stella'];
    expect((await first()).messages.single.isStarred, isTrue);
  });

  test('taken off by the user, it does not come back', () async {
    h
      ..deliver(msg('m1', labelIds: [inboxLabelId]))
      ..categories['m1'] = ['Postino: Stella'];
    final cursor = (await first()).cursor;
    await h.provider.applyAction('m1', const Unstar());
    final batch = await next(cursor);
    expect(batch.messages.single.isStarred, isFalse);
  });

  test('put on by another device meanwhile, this one writes nothing over', () async {
    h
      ..deliver(msg('m1', labelIds: [inboxLabelId]))
      ..categories['m1'] = ['Postino: Stella'];
    // The other device wrote between the read and the write: the etag moved.
    h.onRequest = (r) {
      if (r.method != 'PATCH') return;
      h.onRequest = null;
      h.categories['m1'] = [];
      h.deliver(msg('m1', labelIds: [inboxLabelId]));
    };
    expect(await h.provider.initialSync(), isA<Ok<SyncBatch>>());
    expect(patches(), 1);
    expect(h.categories['m1'], isEmpty);
  });
}
