// Contract suite of Svuota Cestino (#378): every adapter passes the same cases.
import 'package:flutter_test/flutter_test.dart';
import 'package:postino/core/domain/mail_provider.dart';
import 'package:postino/core/domain/message.dart';
import 'package:postino/core/domain/result.dart';
import 'package:postino/core/domain/trash_purge.dart';

import '../../support/fake_mail_provider.dart';
import '../../support/gmail_recorded.dart' show isErr, okValue;
import 'mail_provider_contract.dart';

/// Nothing of the user's holds the messages.
Future<Set<String>> all(Set<String> ids) async => ids;

/// Deletes [ids] a batch at a time.
Future<Set<String>> purge(MailProvider p, Iterable<String> ids) async {
  final deleted = <String>{};
  for (final left = ids.toList(); left.isNotEmpty; left.removeRange(0, left.length.clamp(0, p.purgeBatch))) {
    final done = await p.purgeTrash(left.take(p.purgeBatch).toSet(), confirm: all);
    expect(done.failure, isNull);
    deleted.addAll(done.deleted);
  }
  return deleted;
}

void mailProviderTrashContract(String name, CreateHarness create) {
  group('MailProvider Svuota Cestino contract: $name', () {
    late ContractHarness h;
    setUp(() async => h = await create());
    tearDown(() => h.dispose());

    Message trashed(String key, {DateTime? date}) => msg(key, labelIds: const [trashLabelId], date: date);
    Future<Set<String>> trash() async => okValue(await h.provider.trash()).keys.toSet();

    test('the Cestino comes whole: every page, older than the sync window too, nothing of elsewhere', () async {
      for (final key in ['a', 'b', 'c', 'd']) {
        await h.deliver(trashed(key));
      }
      await h.deliver(trashed('o', date: DateTime.utc(2019, 5)));
      await h.deliver(msg('i'));
      await h.deliver(msg('v', labelIds: [h.viaggiId]));
      expect(await trash(), {
        for (final key in ['a', 'b', 'c', 'd', 'o']) h.idOf(key),
      });
    });

    test('an empty Cestino is empty', () async {
      await h.deliver(msg('i'));
      expect(await trash(), isEmpty);
    });

    test('a folder under the Cestino is not the Cestino', () async {
      final under = await h.folderUnderTrash();
      if (under == null) return;
      await h.deliver(trashed('a'));
      await h.deliver(msg('s', labelIds: [under]));
      final ids = await trash();
      expect(ids, {h.idOf('a')});
      expect(await purge(h.provider, ids), ids);
      // Read by its id: the sync of Outlook leaves those folders out.
      okValue(await h.provider.fetchBody(h.idOf('s')));
    });

    test('what is deleted is gone, of any age; what came to the Cestino later stays', () async {
      await h.deliver(trashed('a'));
      await h.deliver(trashed('o', date: DateTime.utc(2019, 5)));
      await h.deliver(trashed('c'));
      final ids = await trash();
      await h.deliver(trashed('later'));
      expect(await purge(h.provider, ids), ids);
      expect(await trash(), {h.idOf('later')});
    });

    test('a message restored elsewhere since is left where it is', () async {
      await h.deliver(trashed('a'));
      await h.deliver(trashed('b'));
      final (a, b) = (h.idOf('a'), h.idOf('b'));
      final ids = await trash();
      await h.deliver(msg('b'));
      final asked = <String>{};
      final done = await h.provider.purgeTrash(
        ids,
        confirm: (ids) async {
          asked.addAll(ids);
          return ids;
        },
      );
      expect(done, TrashPurge(deleted: {a}));
      expect(asked, isNot(contains(b)), reason: 'not about to be deleted');
      expect((await h.current('b')).labelIds, contains(inboxLabelId));
    });

    test('the last word is of who asks: what it does not confirm stays in the Cestino', () async {
      await h.deliver(trashed('a'));
      await h.deliver(trashed('b'));
      final ids = await trash();
      final done = await h.provider.purgeTrash(ids, confirm: (ids) async => {h.idOf('a')});
      expect(done, TrashPurge(deleted: {h.idOf('a')}));
      expect(await trash(), {h.idOf('b')});
      expect(await h.provider.purgeTrash({h.idOf('b')}, confirm: (_) async => const {}), const TrashPurge());
      expect(await trash(), {h.idOf('b')});
    });

    test('asked again for a message already deleted, it deletes nothing', () async {
      await h.deliver(trashed('a'));
      final ids = await trash();
      await purge(h.provider, ids);
      expect(await h.provider.purgeTrash(ids, confirm: all), const TrashPurge());
    });

    test('offline both are an OfflineFailure', () async {
      await h.deliver(trashed('a'));
      final ids = await trash();
      await h.goOffline();
      expect(await h.provider.trash(), isErr<OfflineFailure>());
      final done = await h.provider.purgeTrash(ids, confirm: all);
      expect(done.failure, isA<OfflineFailure>());
      expect(done.deleted, isEmpty);
    });
  });
}
