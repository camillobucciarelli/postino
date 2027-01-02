// Svuota Cestino on IMAP (#378) against recorded answers: UIDPLUS or not, refusals, UIDVALIDITY.
import 'package:flutter_test/flutter_test.dart';
import 'package:postino/core/data/imap/imap_provider.dart';
import 'package:postino/core/domain/result.dart';
import 'package:postino/core/domain/trash_purge.dart';

import '../../../support/fake_platform.dart';
import '../../../support/gmail_recorded.dart' show isErr, okValue;
import '../../../support/recorded_imap_server.dart';

const _account = 'icloud:ada@icloud.com';

/// A Cestino with [uids], those in [marked] with `\Deleted`.
class _Trash(final String capabilities) {
  var uids = [5, 6];
  var marked = <int>{};
  var validity = 7;
  var select = 'OK [READ-WRITE] SELECT completed';
  var search = 'OK SEARCH completed';
  var store = 'OK STORE completed';

  /// What a STORE that takes the mark away answers.
  var unmark = 'OK STORE completed';

  /// What the n-th LOGIN answers, and the SEARCH of a sync (that by date); null: as usual.
  String? Function(int n)? login;
  List<String>? window;
  var logins = 0;

  /// The path of the Cestino; not 'Trash', only its role tells it, which the server says to a LIST that asks.
  var path = 'Trash';
  var expunge = 'OK EXPUNGE completed';

  static Set<int> _set(String s) => {
    for (final part in s.split(','))
      if (part.split(':') case [final from, final to])
        for (var i = int.parse(from); i <= int.parse(to); i++) i
      else
        int.parse(part),
  };

  List<String> answer(String command) {
    final role = path != 'Trash' && command.contains('RETURN (SPECIAL-USE)') ? r'\Trash' : '';
    final folders = [('', 'INBOX'), (role, path), ('', '$path/Vecchi')];
    if (command.startsWith('LOGIN')) {
      if (login?.call(++logins) case final refused?) return [refused];
    }
    if (basics(command, capabilities: capabilities, folders: folders) case final b?) return b;
    final words = command.split(' ');
    if (words.first == 'SELECT') {
      return ['* ${uids.length} EXISTS', '* OK [UIDVALIDITY $validity] UIDs valid', select];
    }
    // Never answered with no status.
    if (command == 'UID SEARCH ALL') return search.isEmpty ? hang : ['* SEARCH ${uids.join(' ')}', search];
    if (command == 'UID SEARCH DELETED') return ['* SEARCH ${marked.join(' ')}'.trim(), search];
    if (command.startsWith('UID SEARCH') && command.contains('SINCE')) return window ?? ['* SEARCH'];
    if (command.startsWith('UID FETCH')) {
      final header = command.contains('MESSAGE-ID');
      return [
        for (final (i, uid) in uids.indexed)
          if (_set(words[2]).contains(uid))
            header
                ? '* ${i + 1} FETCH (UID $uid BODY[HEADER.FIELDS (MESSAGE-ID)] ${literal('Message-ID: <m$uid@example.com>\r\n\r\n')})'
                : '* ${i + 1} FETCH (UID $uid FLAGS ())',
      ];
    }
    if (command.startsWith('UID STORE')) {
      if (command.contains('-FLAGS') && !unmark.startsWith('OK')) return [unmark];
      if (store.startsWith('OK')) {
        command.contains('+FLAGS') ? marked.addAll(_set(words[2])) : marked.removeAll(_set(words[2]));
      }
      return [store];
    }
    if (command.startsWith('UID EXPUNGE') || command == 'EXPUNGE') {
      if (expunge.startsWith('OK')) {
        final go = command == 'EXPUNGE' ? {...marked} : _set(words[2]).intersection(marked);
        uids = [...uids.where((u) => !go.contains(u))];
        marked.removeAll(go);
      }
      return [expunge];
    }
    return ['OK done'];
  }
}

void main() {
  Future<(ImapProvider, RecordedImapServer)> setUpWith(_Trash trash) async {
    final server = await RecordedImapServer.start(trash.answer);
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
    return (p, server);
  }

  Future<Set<String>> all(Set<String> ids) async => ids;
  Iterable<String> writes(RecordedImapServer s) =>
      s.commands.where((c) => c.startsWith('UID STORE') || c.contains('EXPUNGE'));

  test('the list: every UID of the Cestino alone, with its Message-ID', () async {
    final (p, server) = await setUpWith(_Trash('IMAP4rev1 UIDPLUS'));
    expect(okValue(await p.trash()), {'Trash/7/5': '<m5@example.com>', 'Trash/7/6': '<m6@example.com>'});
    expect(server.commands.where((c) => c.startsWith('SELECT')), hasLength(1));
  });

  for (final (answer, failure) in [
    ('NO [INUSE] try again later', isErr<OfflineFailure>()),
    ('NO [NOPERM] not allowed', isErr<RejectedFailure>()),
  ]) {
    test('a SELECT or a SEARCH refused ($answer) is not an empty Cestino', () async {
      final (p, _) = await setUpWith(_Trash('IMAP4rev1 UIDPLUS')..select = answer);
      expect(await p.trash(), failure);
      expect((await p.purgeTrash({'Trash/7/5'}, confirm: all)).failure, isNotNull);
      final (q, _) = await setUpWith(_Trash('IMAP4rev1 UIDPLUS')..search = answer);
      expect(await q.trash(), failure);
    });
  }

  test('with UIDPLUS: marked and expunged together, those UIDs only', () async {
    final trash = _Trash('IMAP4rev1 UIDPLUS')
      ..uids = [5, 6, 8]
      ..marked = {8};
    final (p, server) = await setUpWith(trash);
    expect(
      await p.purgeTrash({'Trash/7/5', 'Trash/7/6'}, confirm: all),
      const TrashPurge(deleted: {'Trash/7/5', 'Trash/7/6'}),
    );
    expect(writes(server), [r'UID STORE 5:6 +FLAGS (\Deleted)', 'UID EXPUNGE 5:6']);
    expect(trash.uids, [8]);
  });

  test('without UIDPLUS: a plain EXPUNGE, which takes nothing else marked', () async {
    final trash = _Trash('IMAP4rev1')
      ..uids = [5, 6, 8]
      ..marked = {8};
    final (p, server) = await setUpWith(trash);
    expect(await p.purgeTrash({'Trash/7/5'}, confirm: all), const TrashPurge(deleted: {'Trash/7/5'}));
    expect(writes(server), [r'UID STORE 8 -FLAGS (\Deleted)', r'UID STORE 5 +FLAGS (\Deleted)', 'EXPUNGE']);
    expect(trash.uids, [6, 8]);
  });

  for (final capabilities in ['IMAP4rev1 UIDPLUS', 'IMAP4rev1']) {
    test('an EXPUNGE refused ($capabilities): a refusal, nothing left marked', () async {
      final trash = _Trash(capabilities)..expunge = 'NO [NOPERM] not allowed';
      final (p, server) = await setUpWith(trash);
      final done = await p.purgeTrash({'Trash/7/5', 'Trash/7/6'}, confirm: all);
      expect(done.failure, isA<RejectedFailure>());
      expect(done.deleted, isEmpty);
      expect(writes(server).last, r'UID STORE 5:6 -FLAGS (\Deleted)');
      expect(trash.marked, isEmpty);
    });
  }

  test('a \\Deleted refused: nothing is expunged', () async {
    final trash = _Trash('IMAP4rev1 UIDPLUS')..store = 'NO [INUSE] try again later';
    final (p, server) = await setUpWith(trash);
    final done = await p.purgeTrash({'Trash/7/5'}, confirm: all);
    expect(done.failure, isA<OfflineFailure>());
    expect(writes(server).where((c) => c.contains('EXPUNGE')), isEmpty);
  });

  test('another UIDVALIDITY: the UIDs are of other messages, nothing is deleted', () async {
    final trash = _Trash('IMAP4rev1 UIDPLUS')..validity = 8;
    final (p, server) = await setUpWith(trash);
    final done = await p.purgeTrash({'Trash/7/5'}, confirm: all);
    expect(done.failure, isNotNull);
    expect(writes(server), isEmpty);
  });

  test('without UIDPLUS: one that stays loses a mark it had before, or the plain EXPUNGE takes it', () async {
    final trash = _Trash('IMAP4rev1')..marked = {5};
    final (p, _) = await setUpWith(trash);
    final done = await p.purgeTrash({'Trash/7/5', 'Trash/7/6'}, confirm: (_) async => {'Trash/7/6'});
    expect(done, const TrashPurge(deleted: {'Trash/7/6'}));
    expect(trash.uids, [5]);
    expect(trash.marked, isEmpty);
  });

  test('an EXPUNGE refused, then the mark not taken away: the refusal told is that of the deletion', () async {
    final trash = _Trash('IMAP4rev1 UIDPLUS')
      ..expunge = 'NO [NOPERM] not allowed'
      ..unmark = 'NO [INUSE] try again later';
    final (p, server) = await setUpWith(trash);
    final done = await p.purgeTrash({'Trash/7/5'}, confirm: all);
    expect(done.failure, isA<RejectedFailure>());
    expect(done.deleted, isEmpty);
    expect(writes(server).last, r'UID STORE 5 -FLAGS (\Deleted)');
  });

  test('the role of the Cestino is asked for as its own connection announces it, also before any other call', () async {
    final (p, server) = await setUpWith(_Trash('IMAP4rev1 UIDPLUS SPECIAL-USE')..path = 'Papelera');
    expect(okValue(await p.trash()).keys, ['Papelera/7/5', 'Papelera/7/6']);
    expect(server.commands.where((c) => c.startsWith('LOGIN')), hasLength(1), reason: 'the shared one never opened');
  });

  group('the list has a connection of its own', () {
    /// A sync whose SEARCH the server never answers, in flight.
    Future<(ImapProvider, RecordedImapServer)> syncing(_Trash trash) async {
      final (p, server) = await setUpWith(trash..window = hang);
      p.initialSync().ignore();
      while (!server.commands.any((c) => c.contains('SINCE'))) {
        await Future<void>.delayed(const Duration(milliseconds: 5));
      }
      return (p, server);
    }

    Future<void> connections(RecordedImapServer server, int n) async {
      for (var i = 0; i < 200 && server.open != n; i++) {
        await Future<void>.delayed(const Duration(milliseconds: 5));
      }
      expect(server.open, n);
    }

    test('a sync in flight does not hold it, and it is closed', () async {
      final (p, server) = await syncing(_Trash('IMAP4rev1 UIDPLUS'));
      expect(okValue(await p.trash().timeout(const Duration(seconds: 5))), hasLength(2));
      await connections(server, 1);
    });

    test('closed after a refusal too', () async {
      final (p, server) = await syncing(_Trash('IMAP4rev1 UIDPLUS')..search = 'NO [NOPERM] not allowed');
      expect(await p.trash().timeout(const Duration(seconds: 5)), isErr<RejectedFailure>());
      await connections(server, 1);
    });

    for (final refusal in [
      'NO [UNAVAILABLE] Maximum number of connections from user+IP exceeded',
      'NO [LIMIT] login denied',
      'NO Too many simultaneous connections',
    ]) {
      test('one connection too many ($refusal): a failure at once, and no wrong password', () async {
        final (p, server) = await syncing(_Trash('IMAP4rev1 UIDPLUS')..login = (n) => n == 2 ? refusal : null);
        expect(await p.trash().timeout(const Duration(seconds: 5)), isErr<OfflineFailure>());
        await connections(server, 1);
      });
    }

    test('a password refused is', () async {
      final (p, _) = await syncing(
        _Trash('IMAP4rev1 UIDPLUS')..login = (n) => n == 2 ? 'NO [AUTHENTICATIONFAILED] wrong password' : null,
      );
      expect(await p.trash().timeout(const Duration(seconds: 5)), isErr<AuthFailure>());
    });

    test('the Account removed meanwhile closes it', () async {
      final (p, server) = await setUpWith(_Trash('IMAP4rev1 UIDPLUS')..search = '');
      final listed = p.trash();
      while (!server.commands.contains('UID SEARCH ALL')) {
        await Future<void>.delayed(const Duration(milliseconds: 5));
      }
      await p.close();
      expect(await listed.timeout(const Duration(seconds: 20)), isErr<OfflineFailure>());
      await connections(server, 0);
    });
  });

  test('an id of another folder is never touched', () async {
    final (p, server) = await setUpWith(_Trash('IMAP4rev1 UIDPLUS'));
    for (final id in ['INBOX/7/5', 'Trash/Vecchi/7/5']) {
      final done = await p.purgeTrash({id}, confirm: all);
      expect(done.deleted, isEmpty);
      expect(done.failure, isNotNull);
    }
    expect(writes(server), isEmpty);
  });
}
