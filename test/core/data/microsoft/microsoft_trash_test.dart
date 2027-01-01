// The Cestino of a Microsoft Account (#318): Posta eliminata synced as the other folders. The adapter on a simulated
// Graph mailbox, then the same mailbox under the real engine, database and search. No network.
import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:postino/core/data/mail_store.dart';
import 'package:postino/core/data/microsoft/graph_http.dart';
import 'package:postino/core/data/sync_engine.dart';
import 'package:postino/core/domain/account.dart';
import 'package:postino/core/domain/inbox_repository.dart';
import 'package:postino/core/domain/mail_action.dart';
import 'package:postino/core/domain/mail_provider.dart';
import 'package:postino/core/domain/message.dart';
import 'package:postino/core/domain/result.dart';
import 'package:postino/core/domain/search_query.dart';
import 'package:postino/core/domain/search_query_parser.dart';
import 'package:postino/core/domain/search_repository.dart';
import 'package:postino/main.dart';

import '../../../support/fake_mail_provider.dart' show msg;
import '../../../support/gmail_recorded.dart' show isErr, okValue;
import '../../../support/graph_harness.dart';
import '../../../support/harness.dart';

/// [cursor] as the version before #318 saved it: no Cestino among its folders.
String _before318(String cursor) {
  final j = jsonDecode(cursor) as Map<String, dynamic>;
  j['version'] = 2;
  (j['messages'] as Map<String, dynamic>).remove('f-deleted');
  return jsonEncode(j);
}

/// The Graph folders whose messages were asked, in order.
List<String> _rounds(GraphHarness h) => [
  for (final r in h.requests)
    if (r.url.path.endsWith('/messages/delta')) r.url.pathSegments[3],
];

Message _old(String id, {String label = inboxLabelId}) =>
    msg(id, date: GraphHarness.now.subtract(const Duration(days: 200)), labelIds: [label]);

void main() {
  group('the adapter', () {
    late GraphHarness h;
    setUp(() => h = GraphHarness());

    Future<SyncBatch> initial() async => okValue(await h.provider.initialSync());
    Future<SyncBatch> next(SyncBatch b) async => okValue(await h.provider.incrementalSync(b.cursor));

    test('the initial sync brings the Cestino in the window, and it is no Etichetta of the user', () async {
      h
        ..deliver(msg('t', labelIds: const [trashLabelId]))
        ..deliver(_old('o', label: trashLabelId));
      final batch = await initial();
      expect(
        {for (final m in batch.messages) m.id: m.labelIds},
        {
          't': [trashLabelId],
        },
      );
      expect(batch.labels!.map((l) => l.id), [h.viaggiId]);
    });

    test('a cursor saved before #318 takes in the Cestino alone; the other folders go on from their links', () async {
      h
        ..deliver(msg('a'))
        ..deliver(msg('t', labelIds: const [trashLabelId]));
      final first = await initial();
      h
        ..deliver(msg('b'))
        ..requests.clear();
      final batch = okValue(await h.provider.incrementalSync(_before318(first.cursor)));
      expect({for (final m in batch.messages) m.id: m.labelIds.first}, {'b': inboxLabelId, 't': trashLabelId});
      expect(batch.removedMessageIds, isEmpty);
      final fresh = h.requests.where(
        (r) => r.url.path.endsWith('/messages/delta') && !r.url.queryParameters.containsKey(r'$deltatoken'),
      );
      expect(fresh.map((r) => r.url.pathSegments[3]).toSet(), {'f-deleted'});

      h.requests.clear();
      final after = await next(batch);
      expect(after.messages, isEmpty);
      expect(h.requests.where((r) => r.url.path.endsWith('/mailFolders')), isEmpty, reason: 'listed again only once');
    });

    test('one more request per sync than the other folders need', () async {
      final first = await initial();
      h.requests.clear();
      await next(first);
      expect(_rounds(h), ['f-inbox', 'f-sent', 'f-drafts', 'f-deleted', 'f-junk', 'f-viaggi']);
      expect(h.requests, hasLength(6 + 2), reason: 'plus the folder delta and the Stella of the Regole');
    });

    test('a message deleted here or elsewhere is in the Cestino, and stays there', () async {
      h
        ..deliver(msg('here'))
        ..deliver(msg('elsewhere'));
      final first = await initial();
      okValue(await h.provider.applyAction('here', const Delete()));
      h.deliver(msg('elsewhere', labelIds: const [trashLabelId]));
      final second = await next(first);
      expect(
        {for (final m in second.messages) m.id: m.labelIds},
        {
          'here': [trashLabelId],
          'elsewhere': [trashLabelId],
        },
      );
      expect(second.removedMessageIds, isEmpty);
      final third = await next(second);
      expect(third.messages, isEmpty);
      expect(third.removedMessageIds, isEmpty);
    });

    // The Cestino is read after the inbox and before Viaggi: the move lands just before its round, when the folder it
    // comes from is read already, or just after it, when that one is still to read.
    for (final (from, before) in [(inboxLabelId, 'f-deleted'), ('f-viaggi', 'f-viaggi')]) {
      test('deleted from $from between two folder rounds: in the Cestino, never gone', () async {
        h.deliver(msg('a', labelIds: [from]));
        final first = await initial();
        var moved = false;
        h.onRequest = (r) {
          if (moved || !r.url.path.contains('$before/messages/delta')) return;
          moved = true;
          h.deliver(msg('a', labelIds: const [trashLabelId]));
        };
        final second = await next(first);
        expect(moved, isTrue);
        final third = await next(second);
        for (final b in [second, third]) {
          expect(b.removedMessageIds, isEmpty);
          expect({for (final m in b.messages) m.labelIds.single}, {trashLabelId});
        }
      });
    }

    test('older than the window, in the cache: deleted, it is in the Cestino all the same', () async {
      final first = await initial();
      h.deliver(_old('o'));
      final cached = await next(first);
      h.deliver(_old('o', label: trashLabelId));
      final batch = await next(cached);
      expect(batch.removedMessageIds, isEmpty);
      expect(batch.messages.single.labelIds, [trashLabelId]);
    });

    test('Ripristina: back in the inbox, not gone with the Cestino', () async {
      h.deliver(msg('a', labelIds: const [trashLabelId]));
      final first = await initial();
      okValue(await h.provider.applyAction('a', const Restore(), expected: Placement.trash));
      final batch = await next(first);
      expect(batch.removedMessageIds, isEmpty);
      expect(batch.messages.single.labelIds, [inboxLabelId]);
    });

    test('the Cestino emptied elsewhere: its messages go', () async {
      for (var i = 0; i < 9; i++) {
        h.deliver(msg('m$i', labelIds: const [trashLabelId]));
      }
      final first = await initial();
      for (var i = 0; i < 9; i++) {
        h.removeRemotely('m$i');
      }
      final batch = await next(first);
      expect(batch.removedMessageIds, unorderedEquals([for (var i = 0; i < 9; i++) 'm$i']));
    });

    test('the Cestino emptied elsewhere, the network gone at the first check: the others are not asked', () async {
      for (var i = 0; i < 9; i++) {
        h.deliver(msg('m$i', labelIds: const [trashLabelId]));
      }
      final first = await initial();
      for (var i = 0; i < 9; i++) {
        h.removeRemotely('m$i');
      }
      final asked = <String>{};
      h.onRequest = (r) {
        if (r.url.pathSegments case [_, 'me', 'messages', final id]) {
          asked.add(id);
          h.goOffline();
        }
      };
      expect(await h.provider.incrementalSync(first.cursor), isErr<Failure>());
      expect(asked, hasLength(lessThan(GraphHttp.maxConcurrent)), reason: 'a slot is left to the user');
    });

    test('gone and moved in the same sync: each message has its own outcome', () async {
      h
        ..deliver(msg('gone'))
        ..deliver(msg('b', labelIds: const [trashLabelId]));
      final first = await initial();
      h
        ..deliver(_old('moved'))
        ..deliver(_old('kept'));
      final cached = await next(first);
      h
        ..removeRemotely('gone')
        ..deliver(_old('moved', label: trashLabelId))
        ..removeRemotely('b')
        ..deliver(_old('kept', label: h.viaggiId));
      final batch = await next(cached);
      expect(batch.removedMessageIds, unorderedEquals(['gone', 'b']));
      expect(
        {for (final m in batch.messages) m.id: m.labelIds},
        {
          'moved': [trashLabelId],
          'kept': [h.viaggiId],
        },
      );
    });

    test('what is inside a subfolder of the Cestino stays out', () async {
      h
        ..createFolderElsewhere('f-sub', 'Vecchia', parent: 'f-deleted')
        ..deliver(msg('s', labelIds: const ['f-sub']))
        ..deliver(msg('t', labelIds: const [trashLabelId]));
      final batch = await initial();
      expect(batch.messages.map((m) => m.id), ['t']);
      expect(batch.labels!.map((l) => l.id), [h.viaggiId]);
    });

    test('the search on Graph leaves the Cestino out', () async {
      h
        ..deliver(msg('a', subject: 'Fattura'))
        ..deliver(msg('t', subject: 'Fattura', labelIds: const [trashLabelId]));
      final page = okValue(await h.provider.search(const SearchQuery(terms: ['fattura'])));
      expect(page.messages.map((m) => m.id), ['a']);
      expect(page.conversationIds, {'t-a'});
    });
  });

  group('in the app', () {
    late Harness app;
    late GraphHarness graph;
    late SyncEngine engine;

    setUp(() async {
      app = await Harness.create();
      graph = GraphHarness();
      await getIt<MailStore>().addAccount(
        const Account(id: 'm', address: 'ada@outlook.com', provider: ProviderKind.microsoft, color: 0, position: 0),
      );
      getIt.registerSingleton<MailProvider>(graph.provider, instanceName: 'm');
      engine = getIt<SyncEngine>();
    });

    Future<List<String>> listed(String labelId) async => [
      for (final e in await getIt<InboxRepository>().watchMessages('m', labelId).first) e.message.id,
    ];
    Future<Set<(String, String)>> unread() => getIt<InboxRepository>().watchUnreadFolders().first;
    Future<List<String>> found(String input) async => [
      for (final e in await getIt<SearchRepository>().watchLocal(parseSearchQuery(input)).first) e.message.id,
    ];

    test('after the update the old unread Cestino arrives: no notification, no unread inbox, no result', () async {
      await engine.syncAll();
      final store = getIt<MailStore>();
      await store.applySync('m', SyncBatch(cursor: _before318((await store.cursor('m'))!)));
      graph.deliver(msg('t', subject: 'Fattura', labelIds: const [trashLabelId]));
      await engine.syncAll();

      expect(await listed(trashLabelId), ['t']);
      expect(await listed(inboxLabelId), isEmpty);
      expect(app.notifications.shown, isEmpty);
      expect(await unread(), {('m', trashLabelId)});
      expect(await found('fattura'), isEmpty);
    });

    test('Elimina, two syncs, Ripristina: in the Cestino, then back in the inbox without a notification', () async {
      graph.deliver(msg('a'));
      await engine.syncAll();
      await engine.act('m', ['a'], const Delete());
      await engine.syncAll();
      await engine.syncAll();
      expect(await listed(trashLabelId), ['a']);
      expect(await listed(inboxLabelId), isEmpty);

      await engine.act('m', ['a'], const Restore());
      await engine.syncAll();
      expect(graph.inFolder('inbox').map((m) => m.id), ['a']);
      expect(await listed(inboxLabelId), ['a']);
      expect(await listed(trashLabelId), isEmpty);
      expect(app.notifications.shown, isEmpty);
    });
  });
}
