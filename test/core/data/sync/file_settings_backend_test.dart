// The file of the Impostazioni the user keeps (#143), through the system's dialogs.
import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:postino/core/data/sync/file_settings_backend.dart';
import 'package:postino/core/domain/result.dart';

import '../../../support/fake_platform.dart';
import '../../../support/fake_report_sharer.dart';

Failure? _failure(Result<Object?> r) => r is Err<Object?> ? r.failure : null;

void main() {
  late FakeFilePicker picker;
  late FakeFileSaver saver;
  late FakeReportSharer sharer;
  late FileSettingsBackend backend;
  setUp(() {
    picker = FakeFilePicker();
    saver = FakeFileSaver();
    sharer = FakeReportSharer();
    backend = FileSettingsBackend(picker, saver, sharer);
  });

  test('with a Save As the text goes where the user picks', () async {
    expect(await backend.write('testo'), isA<Ok<void>>());
    expect(saver.texts, [('testo', 'postino-settings.json')]);
    expect(sharer.shared, isEmpty);
  });

  test('without one (Android, iOS) it goes to the share sheet; closing the sheet is backing out', () async {
    saver.available = false;
    expect(await backend.write('testo'), isA<Ok<void>>());
    expect(sharer.shared, [('testo', 'postino-settings.json', 'postino-settings.json')]);

    sharer.completes = false;
    expect(_failure(await backend.write('testo')), isA<CancelledFailure>());
  });

  test('a disk that refuses the file is a failure, not a throw', () async {
    saver.failure = Exception('disk full');
    expect(_failure(await backend.write('testo')), isA<UnexpectedFailure>());
  });

  test('it reads the file picked; none picked is backing out', () async {
    expect(_failure(await backend.read()), isA<CancelledFailure>());
    picker.next = [pickedFile('x.json', utf8.encode('perché'))];
    expect((await backend.read() as Ok<List<String>>).value, ['perché']);
  });

  test('a file that is not text, too large or unreadable is a failure', () async {
    picker.next = [
      pickedFile('x.png', const [0xff, 0xfe, 0x80]),
    ];
    expect(_failure(await backend.read()), isA<UnexpectedFailure>());

    var read = false;
    picker.next = [
      (
        name: 'x.json',
        size: settingsFileLimitBytes + 1,
        read: () async {
          read = true;
          throw StateError('read');
        },
      ),
    ];
    expect(_failure(await backend.read()), isA<SizeLimitFailure>());
    expect(read, isFalse, reason: 'never loaded in memory');

    picker.failure = Exception('no dialog');
    expect(_failure(await backend.read()), isA<UnexpectedFailure>());
  });
}
