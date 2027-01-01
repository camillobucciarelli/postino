// The background sync on iOS of an IMAP Account with a folder too slow for the budget (#427): the new mail of the inbox
// is saved and notifies all the same, and the next sync brings the rest.
import 'package:flutter_test/flutter_test.dart';
import 'package:postino/core/data/background_sync.dart';
import 'package:postino/core/data/imap/imap_session.dart';
import 'package:postino/core/data/mail_store.dart';
import 'package:postino/core/data/sync_engine.dart';
import 'package:postino/core/domain/account.dart';
import 'package:postino/main.dart';

import '../../support/fake_imap_folders.dart';
import '../../support/harness.dart';
import '../../support/recorded_imap_server.dart';

void main() {
  test('a folder that does not answer does not take the new mail of the inbox along', () async {
    final h = await Harness.create();
    await getIt.unregister<ImapConnector>();
    getIt.registerSingleton<ImapConnector>(plainConnector);
    final folders = {
      for (final name in ['INBOX', 'Lavoro', 'Viaggi']) name: FakeFolder()..deliver('vecchio-$name'),
    };
    final account = FakeImapFolders(folders);
    final server = await RecordedImapServer.start(account.answer);
    addTearDown(server.stop);
    const id = 'icloud:ada@icloud.com';
    await server.remember(h.keychain, id);
    final store = getIt<MailStore>();
    await store.addAccount(
      const Account(id: id, address: 'ada@icloud.com', provider: ProviderKind.icloud, color: 0, position: 0),
    );
    await getIt<SyncEngine>().syncAll();
    expect(await store.messageIds(id), hasLength(3));

    for (final f in folders.values) {
      f.deliver('nuovo');
    }
    account.hanging.add('Lavoro');
    // A moment to read, then the time kept to save.
    final budget = SyncEngine.commitReserve + const Duration(seconds: 1);
    expect(await runSyncTask(budget: budget), isTrue);
    expect([for (final n in h.notifications.shown) n.subject], ['nuovo']);
    expect(await store.messageIds(id), containsAll(['INBOX/7/2', 'Viaggi/7/1']));
    expect(await store.messageIds(id), isNot(contains('Viaggi/7/2')));

    account.hanging.clear();
    expect(await runSyncTask(budget: budget), isTrue);
    expect(await store.messageIds(id), containsAll(['INBOX/7/2', 'Lavoro/7/2', 'Viaggi/7/2']));
    expect(h.notifications.shown, hasLength(1), reason: 'once, and only the inbox notifies');
  });
}
