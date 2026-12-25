// The files added from the device to a Bozza (#416): an encrypted copy in the app's folder under a random id, read
// back, removed with the chip and as soon as no Bozza names it (the launch's cleanup is in attachment_cache_test.dart).
import 'dart:convert';
import 'dart:typed_data';

import 'package:file/file.dart';
import 'package:file/memory.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:postino/core/data/attachment_cache.dart';
import 'package:postino/core/data/attachment_key_store.dart';
import 'package:postino/core/data/device_attachment_files.dart';
import 'package:postino/core/data/mail_store.dart';
import 'package:postino/core/data/postino_database.dart';
import 'package:postino/core/domain/account.dart';
import 'package:postino/core/domain/message.dart';
import 'package:postino/core/domain/result.dart';

import '../../support/fake_platform.dart';
import '../../support/gmail_recorded.dart' show isErr, okValue;

/// A copy left by 1.7.0: in clear, under the bare digits.
const _old = '0123456789abcdef0123456789abcdef';

void main() {
  late MemoryFileSystem fs;
  late PostinoDatabase db;
  late FakeSecureStore keychain;
  late DeviceAttachmentFiles files;
  Directory drafts() => fs.directory('/support/draft-attachments');
  List<String> copies() => [for (final f in drafts().listSync()) f.basename];

  setUp(() async {
    fs = MemoryFileSystem();
    db = PostinoDatabase.inMemory();
    addTearDown(db.close);
    keychain = FakeSecureStore();
    files = DeviceAttachmentFiles(
      await AttachmentStorage.open(
        fs.directory('/support/attachments'),
        fs.directory('/tmp/postino-attachments'),
        drafts(),
      ),
      AttachmentKeyStore(keychain),
      db,
    )..start();
    addTearDown(files.stop);
    for (final (i, id) in ['a', 'b'].indexed) {
      await MailStore(db)
          .addAccount(Account(id: id, address: '$id@example.com', provider: ProviderKind.gmail, color: 0, position: i));
    }
  });

  Future<ForwardedAttachment> add(String text) async =>
      okValue(await files.add(pickedFile('nota.txt', utf8.encode(text))));

  Future<void> save(String account, String id, List<ForwardedAttachment> attachments) => db.draftsDao.save(
    account,
    OutgoingMessage(
      messageId: id,
      from: '$account@example.com',
      to: const [],
      subject: '',
      body: '',
      attachments: attachments,
    ),
    updatedAt: 1,
  );

  /// Added, saved in the Bozza [id], and its composition closed.
  Future<ForwardedAttachment> saved(String account, String id) async {
    final a = await add('ciao');
    await save(account, id, [a]);
    await files.release([a]);
    return a;
  }

  test('add copies the file under a random id, with a safe name, its size and type; bytes reads it back', () async {
    final a = okValue(await files.add(pickedFile('fattura\u202Efdp.exe', utf8.encode('ciao'))));
    expect(a.sourceMessageId, isNull);
    expect(a.attachment.id, matches(RegExp(r'^enc-[0-9a-f]{32}$')));
    expect(a.attachment.name, 'fatturafdp.exe');
    expect(a.attachment.size, 4);
    expect(utf8.decode(okValue(await files.bytes(a.attachment.id))), 'ciao');
    expect(okValue(await files.add(pickedFile('a.pdf', [1]))).attachment.mimeType, 'application/pdf');
  });

  test('the copy on the disk is not in clear', () async {
    final a = await add('un testo segreto');
    final stored = drafts().childFile(a.attachment.id).readAsBytesSync();
    expect(latin1.decode(stored), isNot(contains('segreto')));
  });

  test('a file past 1 MB, encrypted off the UI isolate, reads back the same; so does an empty one', () async {
    final big = Uint8List.fromList(List.generate((1 << 20) + 7, (i) => i % 251));
    final a = okValue(await files.add(pickedFile('grande.bin', big)));
    expect(okValue(await files.bytes(a.attachment.id)), big);
    final empty = okValue(await files.add(pickedFile('vuoto', const [])));
    expect(okValue(await files.bytes(empty.attachment.id)), isEmpty);
  });

  test('a copy left in clear by an earlier version is read as it is', () async {
    drafts().childFile(_old).writeAsStringSync('di prima');
    expect(utf8.decode(okValue(await files.bytes(_old))), 'di prima');
  });

  test('a damaged encrypted copy, or one from another key, is a failure and never its raw bytes', () async {
    final a = await add('ciao');
    final f = drafts().childFile(a.attachment.id);
    final good = f.readAsBytesSync();
    f.writeAsBytesSync([...good]..[20] ^= 1);
    expect(await files.bytes(a.attachment.id), isErr<UnexpectedFailure>());
    f.writeAsBytesSync(good.sublist(0, 10));
    expect(await files.bytes(a.attachment.id), isErr<UnexpectedFailure>());
    f.writeAsStringSync('in chiaro');
    expect(await files.bytes(a.attachment.id), isErr<UnexpectedFailure>());
  });

  test('a file that cannot be read is an UnexpectedFailure, nothing is copied', () async {
    final r = await files.add((name: 'x', size: 1, read: () async => throw const FormatException('gone')));
    expect(r, isErr<UnexpectedFailure>());
    expect(drafts().listSync(), isEmpty);
  });

  test('a copy gone, or an id that is not ours, is an UnexpectedFailure (never NotFound)', () async {
    expect(await files.bytes('0' * 32), isErr<UnexpectedFailure>());
    expect(await files.bytes('../attachments/x'), isErr<UnexpectedFailure>());
  });

  test('remove deletes the copy of a device file and leaves alone a forwarded one and one in use', () async {
    final a = await add('x');
    await files.remove(ForwardedAttachment('m-1', a.attachment));
    await files.remove(a);
    expect(copies(), hasLength(1), reason: 'its composition is open');
    await files.release([a]);
    expect(copies(), isEmpty);
    drafts().childFile(_old).writeAsStringSync('di prima');
    const old = ForwardedAttachment(null, Attachment(id: _old, name: 'v', size: 8, mimeType: 'text/plain'));
    await files.remove(old);
    expect(copies(), isEmpty);
    await files.remove(old);
  });

  test('a copy given up by one composition stays for another open one, even without its Bozza', () async {
    final a = await saved('b', '<y>');
    files
      ..hold([a])
      ..hold([a]);
    await files.release([a]);
    await db.draftsDao.remove('b', '<y>');
    await pumpEventQueue();
    expect(copies(), [a.attachment.id]);
  });

  test('remove leaves a copy a saved Bozza still names', () async {
    final a = await saved('a', '<x>');
    await files.remove(a);
    expect(copies(), [a.attachment.id]);
  });

  test('a Bozza deleted takes its copies at once, in clear or encrypted, and leaves those of the others', () async {
    drafts().childFile(_old).writeAsStringSync('di prima');
    const old = ForwardedAttachment(null, Attachment(id: _old, name: 'v', size: 8, mimeType: 'text/plain'));
    final a = await add('ciao');
    await save('a', '<x>', [a, old]);
    await files.release([a, old]);
    final other = await saved('b', '<y>');
    expect(copies(), hasLength(3));
    await db.draftsDao.remove('a', '<x>');
    await pumpEventQueue();
    expect(copies(), [other.attachment.id]);
  });

  test('an Account removed takes the copies of its Bozze only', () async {
    await saved('a', '<x>');
    final other = await saved('b', '<y>');
    await MailStore(db).removeAccount('a', at: DateTime.utc(2026));
    await pumpEventQueue();
    expect(copies(), [other.attachment.id]);
  });

  test('a Bozza moved to a new Message-ID keeps its copies', () async {
    final a = await saved('a', '<x>');
    await db.draftsDao.rekey('a', '<x>', '<new>');
    await pumpEventQueue();
    expect(copies(), [a.attachment.id]);
    await files.remove(a);
    expect(copies(), [a.attachment.id]);
  });

  test('two Bozze naming the same copy: it goes with the last one', () async {
    final a = await saved('a', '<x>');
    await save('a', '<y>', [a]);
    await db.draftsDao.remove('a', '<x>');
    await pumpEventQueue();
    expect(copies(), hasLength(1));
    await db.draftsDao.remove('a', '<y>');
    await pumpEventQueue();
    expect(copies(), isEmpty);
  });

  test('a Bozza dropped while its composition is open keeps its copies until the last one closes', () async {
    final a = await saved('a', '<x>');
    files
      ..hold([a])
      ..hold([a]);
    await db.draftsDao.remove('a', '<x>');
    await pumpEventQueue();
    await files.release([a]);
    expect(copies(), hasLength(1));
    // The next edit saves the Bozza again: its file is still there.
    await save('a', '<x>', [a]);
    await files.release([a]);
    expect(utf8.decode(okValue(await files.bytes(a.attachment.id))), 'ciao');
    await db.draftsDao.remove('a', '<x>');
    await pumpEventQueue();
    expect(copies(), isEmpty);
  });

  test('a file just added, in no Bozza yet, outlives a cleanup', () async {
    final a = await add('ciao');
    await saved('a', '<x>');
    await db.draftsDao.remove('a', '<x>');
    await pumpEventQueue();
    expect(copies(), [a.attachment.id]);
  });
}
