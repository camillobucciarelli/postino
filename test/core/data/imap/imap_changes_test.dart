// The incremental sync over many folders (#427): the unchanged ones are not opened where the server says so in the
// LIST, and with a limit what was read in time is given, nothing lost of the rest.
import 'package:flutter_test/flutter_test.dart';
import 'package:postino/core/data/imap/imap_folders.dart';
import 'package:postino/core/data/imap/imap_provider.dart';
import 'package:postino/core/data/imap/imap_threads.dart';
import 'package:postino/core/domain/mail_provider.dart';
import 'package:postino/core/domain/message.dart';
import 'package:postino/core/domain/sync_limit.dart';

import '../../../support/fake_imap_folders.dart';
import '../../../support/fake_platform.dart';
import '../../../support/gmail_recorded.dart' show okValue;
import '../../../support/recorded_imap_server.dart';

const _account = 'icloud:ada@icloud.com';
final _now = DateTime.utc(2026, 11, 6);

void main() {
  late RecordedImapServer server;
  late Map<String, FakeFolder> folders;
  late FakeImapFolders account;
  late ImapProvider p;

  /// The app's cache: what the batches brought.
  final cache = <String, Message>{};

  Future<void> start({bool listStatus = false}) async {
    cache.clear();
    folders = {
      for (final name in ['INBOX', 'Altro', 'Lavoro', 'Viaggi']) name: FakeFolder()..deliver('vecchio-$name'),
    };
    account = FakeImapFolders(folders, listStatus: listStatus);
    server = await RecordedImapServer.start(account.answer);
    addTearDown(server.stop);
    final keychain = FakeSecureStore();
    await server.remember(keychain, _account);
    p = ImapProvider(
      _account,
      'ada@icloud.com',
      keychain,
      FakeClock(_now),
      connect: plainConnector,
      storedIds: () async => cache.keys,
      headers: ({required since, required messageIds}) async => [
        for (final m in cache.values)
          if (!m.date.isBefore(since) || messageIds.contains(m.messageId)) m,
      ],
    );
    addTearDown(p.close);
  }

  SyncBatch apply(SyncBatch batch) {
    for (final m in batch.messages) {
      cache[m.id] = m;
    }
    batch.removedMessageIds.forEach(cache.remove);
    server.commands.clear();
    return batch;
  }

  List<String> opened() => [
    for (final c in server.commands)
      if (RegExp('^SELECT "(.+?)"').firstMatch(c) case final m?) m[1]!,
  ];

  SyncLimit limit(Duration left, {Set<String> first = const {}}) => SyncLimit(until: _now.add(left), first: first);

  group('with LIST-STATUS', () {
    setUp(() => start(listStatus: true));

    test('only the inbox and the folders that changed are opened', () async {
      final first = apply(okValue(await p.initialSync()));
      final quiet = okValue(await p.incrementalSync(first.cursor));
      expect(opened(), ['INBOX']);
      expect(quiet.cursor, first.cursor);
      expect(quiet.isComplete, isTrue);
      apply(quiet);

      folders['Lavoro']!.deliver('nuovo');
      folders['Viaggi']!.expunge(1);
      final next = okValue(await p.incrementalSync(first.cursor));
      expect(opened(), ['INBOX', 'Lavoro', 'Viaggi']);
      expect(next.messages.single.id, 'Lavoro/7/2');
      expect(next.removedMessageIds, ['Viaggi/7/1']);
    });

    test('a stored message not followed yet opens its folder', () async {
      final first = apply(okValue(await p.initialSync()));
      folders['Altro']!
        ..deliver('aperto')
        ..expunge(1);
      final next = apply(okValue(await p.incrementalSync(first.cursor)));
      cache['Altro/7/1'] = first.messages.firstWhere((m) => m.id == 'Altro/7/1');
      okValue(await p.incrementalSync(next.cursor));
      expect(opened(), ['INBOX', 'Altro']);
    });
  });

  test('without LIST-STATUS every folder is opened, and the LIST asks for no status', () async {
    await start();
    final first = apply(okValue(await p.initialSync()));
    okValue(await p.incrementalSync(first.cursor));
    expect(opened(), ['INBOX', 'Altro', 'Lavoro', 'Viaggi']);
    expect(server.commands.where((c) => c.contains('STATUS')), isEmpty);
  });

  group('with a limit', () {
    setUp(start);

    test('the inbox, the Etichette that notify, then the rest; time to spare leaves nothing behind', () async {
      final first = apply(okValue(await p.initialSync()));
      final next = okValue(
        await p.incrementalSync(
          first.cursor,
          limit: limit(const Duration(minutes: 1), first: {folderLabelId('Viaggi')}),
        ),
      );
      expect(opened(), ['INBOX', 'Viaggi', 'Altro', 'Lavoro']);
      expect(next.isComplete, isTrue);
    });

    test('the time over midway: what was read is given, the rest comes at the next sync', () async {
      final first = apply(okValue(await p.initialSync()));
      for (final f in folders.values) {
        f.deliver('nuovo');
      }
      account.hanging.add('Altro');
      final cut = okValue(
        await p.incrementalSync(
          first.cursor,
          limit: limit(const Duration(milliseconds: 300), first: {folderLabelId('Viaggi')}),
        ),
      );
      expect(cut.messages.map((m) => m.id), ['INBOX/7/2', 'Viaggi/7/2']);
      expect(opened(), ['INBOX', 'Viaggi', 'Altro'], reason: 'no folder after the one cut');
      expect(cut.isComplete, isFalse);
      apply(cut);

      account.hanging.clear();
      final next = okValue(await p.incrementalSync(cut.cursor));
      expect(server.commands.first, startsWith('LOGIN'), reason: 'never the connection cut under a command');
      expect(next.messages.map((m) => m.id), ['Altro/7/2', 'Lavoro/7/2']);
      expect(next.isComplete, isTrue);
    });

    test('the time already over: the inbox all the same', () async {
      final first = apply(okValue(await p.initialSync()));
      folders['INBOX']!.deliver('nuovo');
      final cut = okValue(await p.incrementalSync(first.cursor, limit: limit(Duration.zero)));
      expect(opened(), ['INBOX']);
      expect(cut.messages.single.id, 'INBOX/7/2');
      expect(cut.isComplete, isFalse);
    });

    test('a message moved to a folder not read yet stays where it was until the next sync', () async {
      final first = apply(okValue(await p.initialSync()));
      folders['INBOX']!
        ..expunge(1)
        ..deliver('nuovo');
      folders['Lavoro']!.deliver('vecchio-INBOX');
      final cut = apply(okValue(await p.incrementalSync(first.cursor, limit: limit(Duration.zero))));
      expect(cut.removedMessageIds, isEmpty);
      expect(cut.messages.single.id, 'INBOX/7/2');

      final next = okValue(await p.incrementalSync(cut.cursor));
      expect(next.removedMessageIds, ['INBOX/7/1']);
      expect(next.messages.single.id, 'Lavoro/7/2', reason: 'the new one of the inbox does not come again');
    });

    test('a folder deleted elsewhere goes only with a whole sync', () async {
      final first = apply(okValue(await p.initialSync()));
      folders.remove('Altro');
      final cut = apply(okValue(await p.incrementalSync(first.cursor, limit: limit(Duration.zero))));
      expect(cut.removedMessageIds, isEmpty);
      expect(okValue(await p.incrementalSync(cut.cursor)).removedMessageIds, ['Altro/7/1']);
    });

    String? conversation(String id) => cache[id]?.conversationId;

    test('replies there was no time to look up: in the Conversazione that the cache says, checked at the next '
        'sync', () async {
      folders['Viaggi']!.deliver('padre', headers: ['References: <radice@example.com>']);
      final first = apply(okValue(await p.initialSync()));
      folders['INBOX']!
        ..deliver('figlio', headers: ['In-Reply-To: <padre@example.com>'])
        ..deliver('nipote', headers: ['In-Reply-To: <figlio@example.com>']);
      final cut = apply(okValue(await p.incrementalSync(first.cursor, limit: limit(Duration.zero))));
      expect([conversation('INBOX/7/2'), conversation('INBOX/7/3')], everyElement('<radice@example.com>'));
      expect(cut.isComplete, isFalse);

      final next = okValue(await p.incrementalSync(cut.cursor));
      expect(next.messages.map((m) => m.id), ['INBOX/7/2', 'INBOX/7/3']);
      expect(next.isComplete, isTrue);
    });

    test('a reply to a message only in a folder not read yet goes to its Conversazione at the next sync, and a cut '
        'sync meanwhile leaves it where it is', () async {
      final first = apply(okValue(await p.initialSync()));
      folders['Viaggi']!.deliver('padre', headers: ['References: <radice@example.com>']);
      folders['INBOX']!.deliver('figlio', headers: ['In-Reply-To: <padre@example.com>']);
      final cut = apply(okValue(await p.incrementalSync(first.cursor, limit: limit(Duration.zero))));
      expect(conversation('INBOX/7/2'), '<padre@example.com>');
      cache['INBOX/7/2'] = withConversation(cache['INBOX/7/2']!, '<altra@example.com>');
      final again = apply(okValue(await p.incrementalSync(cut.cursor, limit: limit(Duration.zero))));
      expect(again.messages.single.conversationId, '<altra@example.com>');

      apply(okValue(await p.incrementalSync(again.cursor)));
      expect(conversation('INBOX/7/2'), '<radice@example.com>');
    });

    test('a parent that came meanwhile wins over the cache', () async {
      final first = apply(okValue(await p.initialSync()));
      folders['INBOX']!.deliver('figlio', headers: ['In-Reply-To: <padre@example.com>']);
      final cut = apply(okValue(await p.incrementalSync(first.cursor, limit: limit(Duration.zero))));
      expect(conversation('INBOX/7/2'), '<padre@example.com>');
      folders['INBOX']!
        ..deliver('padre', headers: ['References: <radice@example.com>'])
        ..deliver('nipote', headers: ['In-Reply-To: <figlio@example.com>'])
        ..deliver('altro', headers: ['In-Reply-To: <ignoto@example.com>']);
      apply(okValue(await p.incrementalSync(cut.cursor, limit: limit(Duration.zero))));
      expect([
        for (final n in [2, 3, 4]) conversation('INBOX/7/$n'),
      ], everyElement('<radice@example.com>'));
    });

    test('one moved by another device stays in the Conversazione of its copy', () async {
      folders['Viaggi']!.deliver('padre', headers: ['References: <radice@example.com>']);
      folders['Altro']!.deliver('figlio', headers: ['In-Reply-To: <padre@example.com>']);
      final first = apply(okValue(await p.initialSync()));
      expect(conversation('Altro/7/2'), '<radice@example.com>');
      cache.remove('Viaggi/7/${cache.keys.where((id) => id.startsWith('Viaggi/')).length}');
      folders['Altro']!.expunge(2);
      folders['INBOX']!.deliver('figlio', headers: ['In-Reply-To: <padre@example.com>']);
      apply(okValue(await p.incrementalSync(first.cursor, limit: limit(Duration.zero))));
      expect(conversation('INBOX/7/2'), '<radice@example.com>');
    });

    test('one moved to Spam leaves the Conversazione of its copy', () async {
      folders['Indesiderata'] = FakeFolder(flags: r'\Junk');
      folders['INBOX']!
        ..deliver('padre', headers: ['References: <radice@example.com>'])
        ..deliver('figlio', headers: ['In-Reply-To: <padre@example.com>']);
      final first = apply(okValue(await p.initialSync()));
      expect(conversation('INBOX/7/3'), '<radice@example.com>');
      folders['INBOX']!.expunge(3);
      folders['Indesiderata']!.deliver('figlio', headers: ['In-Reply-To: <padre@example.com>']);
      account.hangingSearch = 'HEADER Message-ID';
      final cut = apply(
        okValue(await p.incrementalSync(first.cursor, limit: limit(const Duration(milliseconds: 400)))),
      );
      expect(cut.isComplete, isFalse);
      expect(conversation('Indesiderata/7/1'), 'Indesiderata/7/1');
    });

    test('the time over during that lookup: every folder was read, so what is gone goes', () async {
      folders['Viaggi']!.deliver('padre', headers: ['References: <radice@example.com>']);
      final first = apply(okValue(await p.initialSync()));
      folders['INBOX']!.deliver('figlio', headers: ['In-Reply-To: <padre@example.com>']);
      folders['Altro']!.expunge(1);
      account.hangingSearch = 'HEADER Message-ID';
      final cut = okValue(await p.incrementalSync(first.cursor, limit: limit(const Duration(milliseconds: 400))));
      expect(opened().take(4), ['INBOX', 'Altro', 'Lavoro', 'Viaggi']);
      expect(cut.messages.single.id, 'INBOX/7/2');
      expect(cut.removedMessageIds, ['Altro/7/1']);
      expect(cut.isComplete, isFalse);
      apply(cut);

      account.hangingSearch = null;
      apply(okValue(await p.incrementalSync(cut.cursor)));
      expect(conversation('INBOX/7/2'), '<radice@example.com>');
    });

    test('a new UIDVALIDITY: the old ids go at once, they are no longer anything', () async {
      final first = apply(okValue(await p.initialSync()));
      folders['INBOX']!.uidValidity = 8;
      final cut = okValue(await p.incrementalSync(first.cursor, limit: limit(Duration.zero)));
      expect(cut.removedMessageIds, ['INBOX/7/1']);
      expect(cut.messages.single.id, 'INBOX/8/1');
    });
  });
}
