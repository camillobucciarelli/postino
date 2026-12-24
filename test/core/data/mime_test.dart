// renderMimeFetching (#37, #416): a forwarded attachment comes through `fetch`, a file from the device off the disk,
// offline too and without asking `fetch`; a copy gone fails the render.
import 'dart:convert';

import 'package:enough_mail/enough_mail.dart' show MimeMessage;
import 'package:file/memory.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get_it/get_it.dart';
import 'package:postino/core/data/attachment_cache.dart';
import 'package:postino/core/data/attachment_key_store.dart';
import 'package:postino/core/data/device_attachment_files.dart';
import 'package:postino/core/data/mime.dart';
import 'package:postino/core/data/postino_database.dart';
import 'package:postino/core/domain/device_attachments.dart';
import 'package:postino/core/domain/message.dart';
import 'package:postino/core/domain/result.dart';

import '../../support/fake_platform.dart';
import '../../support/gmail_recorded.dart' show isErr, okValue;

void main() {
  late DeviceAttachmentFiles files;
  final fetched = <String>[];

  Future<Result<AttachmentBytes>> fetch(String messageId, String attachmentId) async {
    fetched.add('$messageId/$attachmentId');
    return Ok(AttachmentBytes.fromList(utf8.encode('inoltrato')));
  }

  OutgoingMessage message(List<ForwardedAttachment> attachments) => OutgoingMessage(
    messageId: '<m@example.com>',
    from: 'a@example.com',
    to: const ['b@example.com'],
    subject: 'File',
    body: '<p>Ecco</p>',
    attachments: attachments,
  );

  setUp(() async {
    fetched.clear();
    final fs = MemoryFileSystem();
    final db = PostinoDatabase.inMemory();
    addTearDown(db.close);
    files = DeviceAttachmentFiles(
      await AttachmentStorage.open(fs.directory('/c'), fs.directory('/t'), fs.directory('/d')),
      AttachmentKeyStore(FakeSecureStore()),
      db,
    );
    GetIt.I.registerSingleton<DeviceAttachments>(files);
  });
  tearDown(GetIt.I.reset);

  test('a file from the device is read off the disk, a forwarded one fetched, in order', () async {
    final local = okValue(await files.add(pickedFile('nota.txt', utf8.encode('dal disco'))));
    const forwarded = ForwardedAttachment('m-1', Attachment(id: '7', name: 'a.txt', size: 9, mimeType: 'text/plain'));
    final raw = okValue(await renderMimeFetching(message([local, forwarded]), DateTime.utc(2026), fetch));

    expect(fetched, ['m-1/7']);
    final mime = MimeMessage.parseFromText(raw);
    expect(mime.mediaType.text, 'multipart/mixed');
    final parts = mime.findContentInfo();
    expect([for (final p in parts) p.fileName], ['nota.txt', 'a.txt']);
    expect(parts.first.mediaType?.text, 'text/plain');
    expect(
      [for (final p in parts) utf8.decode(mime.getPart(p.fetchId)!.decodeContentBinary()!)],
      ['dal disco', 'inoltrato'],
    );
  });

  test('a copy gone fails as Unexpected: never NotFound, which would drop the Bozza', () async {
    final local = okValue(await files.add(pickedFile('nota.txt', [1])));
    await files.release([local]);
    expect(await renderMimeFetching(message([local]), DateTime.utc(2026), fetch), isErr<UnexpectedFailure>());
  });
}
