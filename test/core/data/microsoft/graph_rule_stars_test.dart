// The Stella of the Regole of Outlook (#445): a category that the first sync turns into the flag, once.
import 'dart:async';
import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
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

  for (final (name, failure) in [('refused', http.ClientException('x')), ('too slow', TimeoutException('x'))]) {
    test('a search $name never stops the sync: the Stella comes at the next one', () async {
      h
        ..deliver(msg('m1', labelIds: [inboxLabelId]))
        ..categories['m1'] = ['Postino: Stella']
        ..categoriesFailure = failure;
      final batch = await first();
      expect(batch.messages.single.isStarred, isFalse);
      h.categoriesFailure = null;
      expect((await next(batch.cursor)).messages.single.isStarred, isTrue);
    });
  }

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
