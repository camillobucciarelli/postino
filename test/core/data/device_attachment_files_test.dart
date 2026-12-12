// The files added from the device to a Bozza (#416): a copy in the app's folder under a random id, read back, removed
// with the chip; the launch removes the copies no Bozza names, once they are old enough not to be a Bozza being saved.
import 'dart:convert';

import 'package:file/file.dart';
import 'package:file/memory.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:postino/core/data/attachment_cache.dart';
import 'package:postino/core/data/device_attachment_files.dart';
import 'package:postino/core/domain/message.dart';
import 'package:postino/core/domain/result.dart';

import '../../support/fake_platform.dart';
import '../../support/gmail_recorded.dart' show isErr, okValue;

void main() {
  late MemoryFileSystem fs;
  late DeviceAttachmentFiles files;
  Directory drafts() => fs.directory('/support/draft-attachments');

  Future<AttachmentStorage> open({Set<String> keep = const {}}) => AttachmentStorage.open(
    fs.directory('/support/attachments'),
    fs.directory('/tmp/postino-attachments'),
    drafts(),
    keep: keep,
  );

  setUp(() async {
    fs = MemoryFileSystem();
    files = DeviceAttachmentFiles(await open());
  });

  test('add copies the file under a random id, with a safe name, its size and type; bytes reads it back', () async {
    final a = okValue(await files.add(pickedFile('fattura\u202Efdp.exe', utf8.encode('ciao'))));
    expect(a.sourceMessageId, isNull);
    expect(a.attachment.id, matches(RegExp(r'^[0-9a-f]{32}$')));
    expect(a.attachment.name, 'fatturafdp.exe');
    expect(a.attachment.size, 4);
    expect(drafts().childFile(a.attachment.id).readAsStringSync(), 'ciao');
    expect(utf8.decode(okValue(await files.bytes(a.attachment.id))), 'ciao');
    expect(okValue(await files.add(pickedFile('a.pdf', [1]))).attachment.mimeType, 'application/pdf');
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

  test('remove deletes the copy of a device file and leaves a forwarded one alone', () async {
    final a = okValue(await files.add(pickedFile('a.txt', [1])));
    await files.remove(ForwardedAttachment('m-1', a.attachment));
    expect(drafts().listSync(), hasLength(1));
    await files.remove(a);
    expect(drafts().listSync(), isEmpty);
    await files.remove(a);
  });

  test('the launch removes the old copies no Bozza names; named or recent ones stay', () async {
    final old = DateTime.now().subtract(const Duration(hours: 2));
    for (final name in ['kept', 'orphan']) {
      drafts().childFile(name)
        ..writeAsBytesSync([1])
        ..setLastModifiedSync(old);
    }
    drafts().childFile('fresh').writeAsBytesSync([1]);
    await open(keep: {'kept'});
    expect(drafts().listSync().map((f) => f.basename).toSet(), {'kept', 'fresh'});
  });
}
