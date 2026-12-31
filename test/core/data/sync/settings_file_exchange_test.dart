// Export and import of the Impostazioni di Postino (#143, ADR 0016): two devices, one file between them on disk.
import 'dart:convert';
import 'dart:io';

import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:flutter_test/flutter_test.dart';
import 'package:postino/core/data/accounts_lock.dart';
import 'package:postino/core/data/device_settings_store.dart';
import 'package:postino/core/data/postino_database.dart';
import 'package:postino/core/data/settings_sync.dart';
import 'package:postino/core/data/sync/settings_file_exchange.dart';
import 'package:postino/core/domain/result.dart';
import 'package:postino/core/domain/settings_backend.dart';
import 'package:postino/core/domain/settings_document.dart';
import 'package:postino/core/domain/settings_entry.dart';

import '../../../support/fake_platform.dart';
import '../../../support/fake_settings_backend.dart';

/// A real file on disk, picked by every device.
class _DiskBackend(final File file) implements SettingsBackend {
  @override
  bool get mayBePlain => true;

  @override
  Future<Result<List<String>>> read() async => Ok([file.readAsStringSync()]);
  @override
  Future<Result<void>> write(String text) async {
    file.writeAsStringSync(text);
    return const Ok(null);
  }

  @override
  Future<Result<void>> dropDuplicates() async => const Ok(null);
}

const _ada = 'accounts/gmail:ada@gmail.com';
const _adaValue = '{"address":"ada@gmail.com","provider":"gmail","color":3,"position":0}';

void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  late Directory dir;
  late File file;
  late PostinoDatabase a;
  late PostinoDatabase b;
  late SettingsFileExchange onA;
  late SettingsFileExchange onB;
  final t0 = DateTime.utc(2026, 12, 24, 9);
  final t1 = t0.add(const Duration(minutes: 1));

  setUp(() {
    dir = Directory.systemTemp.createTempSync('postino-settings');
    file = File('${dir.path}/postino-settings.json');
    a = PostinoDatabase.inMemory();
    b = PostinoDatabase.inMemory();
    onA = SettingsFileExchange(a, FakeClock(t1), backend: () => _DiskBackend(file));
    onB = SettingsFileExchange(b, FakeClock(t1), backend: () => _DiskBackend(file));
  });
  tearDown(() async {
    await a.close();
    await b.close();
    dir.deleteSync(recursive: true);
  });

  Future<int> import(SettingsFileExchange x) async => (await x.importFile() as Ok<int>).value;
  void put(Map<String, Object?> entries, {int schema = 3}) =>
      file.writeAsStringSync(jsonEncode({'schemaVersion': schema, 'entries': entries}));
  Map<String, Object?> voce(Object? value, {int at = 1, bool deleted = false}) => {
    'value': value,
    'updatedAt': at,
    'deviceId': 'x',
    'deleted': deleted,
  };

  test('what one device exports the other has after the import, Accounts and tombstones included', () async {
    await a.postinoSettingsDao.write(_ada, _adaValue, at: t0);
    await a.postinoSettingsDao.write('auto_labels/gmail:ada@gmail.com', '{"L1":{"automatic":true}}', at: t0);
    await a.postinoSettingsDao.write('swipe/left', null, at: t0);
    expect(await onA.exportFile(), isA<Ok<void>>());

    final doc = jsonDecode(file.readAsStringSync()) as Map<String, Object?>;
    expect(doc['schemaVersion'], settingsSchemaVersion, reason: 'the document of the file on Drive');

    expect(await import(onB), 3);
    expect((await b.postinoSettingsDao.entries()).toSet(), (await a.postinoSettingsDao.entries()).toSet());
    expect(await import(onB), 0, reason: 'nothing left to take');
  });

  test('no credential, not even its fingerprint, is in the exported file', () async {
    await a.postinoSettingsDao.write(_ada, _adaValue, at: t0);
    for (final key in ['imap:ada@example.com', 'gmail:ada@gmail.com/client']) {
      await a.postinoSettingsDao.write('credentials/$key', '{"fingerprint":"f00d"}', at: t0);
    }
    await onA.exportFile();
    final text = file.readAsStringSync();
    expect(((jsonDecode(text) as Map<String, Object?>)['entries']! as Map).keys, [_ada]);
    expect(text, isNot(contains('credentials/')));
    expect(text, isNot(contains('f00d')));
  });

  test('credentials and voci outside the closed list in a file are ignored', () async {
    put({
      'credentials/imap:ada@example.com': voce({'password': 'p'}),
      'future/x': voce(1),
      'swipe/left': voce('archive'),
    });
    expect(await import(onB), 1);
    expect((await b.postinoSettingsDao.entries()).map((e) => e.key), ['swipe/left']);
  });

  test('per voce the last one wins, and different voci both stay', () async {
    await a.postinoSettingsDao.write('swipe/left', '"archive"', at: t0);
    await a.postinoSettingsDao.write('swipe/right', '"star"', at: t1);
    await onA.exportFile();
    await b.postinoSettingsDao.write('swipe/left', '"delete"', at: t1);
    await b.postinoSettingsDao.write('swipe/right', '"read"', at: t0);
    await b.postinoSettingsDao.write(_ada, _adaValue, at: t0);
    expect(await import(onB), 1);
    expect(await b.postinoSettingsDao.read('swipe/left'), '"delete"');
    expect(await b.postinoSettingsDao.read('swipe/right'), '"star"');
    expect(await b.postinoSettingsDao.read(_ada), _adaValue);
  });

  test('at the same updatedAt the greater deviceId wins', () async {
    SettingsEntry entry(String device, String value) =>
        SettingsEntry(key: 'swipe/left', value: value, updatedAt: 5, deviceId: device);
    await b.postinoSettingsDao.applyRemote([entry('m', '"delete"')]);
    await a.postinoSettingsDao.applyRemote([entry('c', '"archive"')]);
    await onA.exportFile();
    expect(await import(onB), 0);
    await a.postinoSettingsDao.applyRemote([entry('z', '"archive"')]);
    await onA.exportFile();
    expect(await import(onB), 1);
    expect(await b.postinoSettingsDao.read('swipe/left'), '"archive"');
  });

  test('a tombstone beats an older voce, and not a newer one', () async {
    await b.postinoSettingsDao.write('swipe/left', '"star"', at: t0);
    put({'swipe/left': voce(null, at: t0.millisecondsSinceEpoch - 1, deleted: true)});
    expect(await import(onB), 0);
    put({'swipe/left': voce(null, at: t1.millisecondsSinceEpoch, deleted: true)});
    expect(await import(onB), 1);
    expect(await b.postinoSettingsDao.read('swipe/left'), isNull);
  });

  for (final (what, connect) in [
    ('with the sync off, without a date', () => b.postinoSettingsDao.writeBeforeSync(_ada, _adaValue)),
    ('with an older date', () => b.postinoSettingsDao.write(_ada, _adaValue, at: t0)),
  ]) {
    test('no removal in a file takes away an Account connected here $what', () async {
      const labels = 'auto_labels/gmail:ada@gmail.com';
      await connect();
      await b.postinoSettingsDao.write(labels, '{"L1":{"automatic":true}}', at: t0);
      put({
        _ada: voce(null, at: t1.millisecondsSinceEpoch, deleted: true),
        labels: voce(null, at: t1.millisecondsSinceEpoch, deleted: true),
      });
      expect(await import(onB), 0);
      expect(await b.postinoSettingsDao.read(_ada), _adaValue);
      expect(await b.postinoSettingsDao.read(labels), isNotNull);
    });
  }

  for (final (what, at) in [
    ('negative', -1),
    ('in the future', t1.add(const Duration(days: 1)).millisecondsSinceEpoch),
    ('at the greatest integer', 0x7fffffffffffffff),
  ]) {
    test('a voce with a date $what is left out, and alone it is an error', () async {
      put({'swipe/left': voce('star', at: at), 'swipe/right': voce('archive')});
      expect(await import(onB), 1);
      expect((await b.postinoSettingsDao.entries()).map((e) => e.key), ['swipe/right']);

      put({'swipe/left': voce('star', at: at)});
      expect(await onB.importFile(), isA<Err<int>>());
      expect(await b.postinoSettingsDao.read('swipe/left'), isNull);
    });
  }

  test('a voce from a clock slightly ahead is taken', () async {
    put({'swipe/left': voce('star', at: t1.add(const Duration(minutes: 5)).millisecondsSinceEpoch)});
    expect(await import(onB), 1);
  });

  test('a change here after an import wins over the file', () async {
    put({'swipe/left': voce('star', at: 0x7fffffffffffffff), 'swipe/right': voce('star')});
    await import(onB);
    await b.postinoSettingsDao.write('swipe/left', '"archive"', at: t1);
    await import(onB);
    expect(await b.postinoSettingsDao.read('swipe/left'), '"archive"');
  });

  test('files of an older and of a newer schema are read, and never written', () async {
    for (final (schema, value) in [(1, 'archive'), (settingsSchemaVersion + 1, 'star')]) {
      put({'swipe/left': voce(value, at: schema)}, schema: schema);
      final before = file.readAsStringSync();
      expect(await import(onB), 1);
      expect(await b.postinoSettingsDao.read('swipe/left'), '"$value"');
      expect(file.readAsStringSync(), before);
    }
  });

  for (final (what, text) in [
    ('invalid JSON', '{"schemaVersion":3,'),
    ('no entries', '{"schemaVersion":3}'),
    ('a schema below 1', '{"schemaVersion":0,"entries":{}}'),
    ('a file of voci none of which reads', '{"schemaVersion":3,"entries":{"swipe/left":{"value":"star"}}}'),
    ('the sealed file of Drive', sealedWith({'schemaVersion': 3, 'entries': <String, Object?>{}})),
  ]) {
    test('$what is refused and changes nothing here', () async {
      await b.postinoSettingsDao.write('swipe/left', '"delete"', at: t0);
      final before = await b.postinoSettingsDao.entries();
      file.writeAsStringSync(text);
      expect(await onB.importFile(), isA<Err<int>>());
      expect(await b.postinoSettingsDao.entries(), before);
      expect(file.readAsStringSync(), text);
    });
  }

  test('backing out is passed on as it is', () async {
    final x = SettingsFileExchange(
      b,
      FakeClock(t1),
      backend: () => FakeSettingsBackend()..readFailure = const CancelledFailure(),
    );
    expect((await x.importFile() as Err<int>).failure, isA<CancelledFailure>());
  });

  /// The sync of [b] with [drive], on.
  Future<SettingsSync> syncOn(FakeSettingsBackend drive) async {
    final settings = DeviceSettingsStore(b);
    await settings.setSyncSpace(testSpace);
    return SettingsSync(
      b,
      settings,
      FakeClock(t1),
      FakeConnectivity(),
      keysWith(testSyncKey),
      FakeSecureStore(),
      AccountsLock(),
      backendFor: (_) => drive,
    );
  }

  test('with the sync on, what was imported is uploaded to Drive', () async {
    final drive = FakeSettingsBackend();
    final sync = await syncOn(drive);
    await sync.syncNow();
    put({'swipe/left': voce('archive')});
    await import(onB);
    expect(await b.postinoSettingsDao.watchDirty().first, 1, reason: 'the scheduler sees a local change');
    await sync.syncNow();
    expect(drive.entries().keys, ['swipe/left']);
    expect(await b.postinoSettingsDao.watchDirty().first, 0);
  });

  test('the removal in a file of an Account not here never reaches the other devices', () async {
    final drive = FakeSettingsBackend()
      ..file = sealedWith({
        'schemaVersion': 3,
        'entries': {_ada: voce(jsonDecode(_adaValue), at: t0.millisecondsSinceEpoch)},
      });
    final sync = await syncOn(drive);
    put({_ada: voce(null, at: t1.millisecondsSinceEpoch, deleted: true)});
    final changed = await import(onB);
    await sync.syncNow();
    expect((drive.entries()[_ada]! as Map)['deleted'], isFalse, reason: 'still connected on the other devices');
    expect(await b.postinoSettingsDao.read(_ada), isNotNull);
    expect(changed, 0, reason: 'a valid file with nothing to take, not an error');
  });
}
