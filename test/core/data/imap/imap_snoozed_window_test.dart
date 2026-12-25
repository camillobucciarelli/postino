// Posticipati on IMAP (#443), against recorded responses.
import 'package:flutter_test/flutter_test.dart';
import 'package:postino/core/data/imap/imap_provider.dart';

import '../../../support/fake_platform.dart';
import '../../../support/gmail_recorded.dart' show okValue;
import '../../../support/recorded_imap_server.dart';

const _account = 'icloud:ada@icloud.com';

void main() {
  test('the initial sync asks for all of Posticipati, older than the window too', () async {
    final server = await RecordedImapServer.start((c) {
      if (basics(c, capabilities: 'IMAP4rev1', folders: const [('', 'INBOX'), ('', 'Posticipati')]) case final b?) {
        return b;
      }
      if (c.startsWith('SELECT')) {
        return ['* 0 EXISTS', '* OK [UIDVALIDITY 7] ok', '* OK [UIDNEXT 1] ok', 'OK [READ-WRITE] SELECT completed'];
      }
      return c.startsWith('UID SEARCH') ? ['* SEARCH'] : ['BAD unexpected $c'];
    });
    addTearDown(server.stop);
    final keychain = FakeSecureStore();
    await server.remember(keychain, _account);
    final p = ImapProvider(
      _account,
      'ada@icloud.com',
      keychain,
      FakeClock(DateTime.utc(2026, 11, 6)),
      connect: plainConnector,
    );
    addTearDown(p.close);

    okValue(await p.initialSync());
    expect(server.commands.where((c) => c.startsWith('UID SEARCH')), [
      startsWith('UID SEARCH SINCE'),
      startsWith('UID SEARCH ALL'),
    ]);
  });
}
