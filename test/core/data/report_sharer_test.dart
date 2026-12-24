import 'package:file/file.dart';
import 'package:file/memory.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:postino/core/data/report_sharer.dart';
import 'package:postino/core/data/report_sharer_module.dart';
import 'package:share_plus/share_plus.dart';

void main() {
  for (final (path, mimeType) in [('/tmp/log.txt', 'text/plain'), ('/tmp/postino-settings.json', 'application/json')]) {
    test('$path goes out as $mimeType', () async {
      ShareParams? params;
      await sharePlusFile(
        path,
        'Oggetto',
        share: (p) async {
          params = p;
          return const ShareResult('', ShareResultStatus.success);
        },
      );
      expect(params!.files!.single.mimeType, mimeType);
      expect(params!.subject, 'Oggetto');
    });
  }

  test('only a sheet known to be closed is backing out', () async {
    for (final status in ShareResultStatus.values) {
      final done = await sharePlusFile('/tmp/log.txt', '', share: (_) async => ShareResult('', status));
      expect(done, status != ShareResultStatus.dismissed, reason: status.name);
    }
  });

  test('the decrypted file is written for the share sheet and deleted at the next start', () async {
    final fs = MemoryFileSystem();
    final dir = fs.directory('/tmp/postino-report');
    final shared = <(String, String)>[];
    final sharer = await SystemReportSharer.open(dir, (path, subject) async {
      shared.add((fs.file(path).readAsStringSync(), subject));
      return true;
    });

    await sharer.share(text: 'il log', name: 'postino-log.txt', subject: 'Oggetto');
    expect(shared.first, ('il log', 'Oggetto'));

    // Each share has its own folder: a target still reading the first file does not see the second overwrite it.
    await sharer.share(text: 'altro', name: 'postino-log.txt', subject: 'Oggetto');
    expect(dir.listSync(recursive: true).whereType<File>(), hasLength(2));

    // The next start.
    await SystemReportSharer.open(dir, (_, _) async => true);
    expect(dir.existsSync(), isFalse);
  });
}
