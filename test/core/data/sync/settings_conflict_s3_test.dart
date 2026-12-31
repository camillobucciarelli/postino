// Two devices on the same file in a bucket (#463, ADR 0026), as `settings_conflict_test.dart` on Dropbox: a write in
// between never loses a voce, and a file in clear is refused.
import 'dart:convert';

import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:flutter_test/flutter_test.dart';
import 'package:postino/core/data/accounts_lock.dart';
import 'package:postino/core/data/auto_labels_store.dart';
import 'package:postino/core/data/device_settings_store.dart';
import 'package:postino/core/data/postino_database.dart';
import 'package:postino/core/data/s3/s3_credentials.dart';
import 'package:postino/core/data/settings_sync.dart';
import 'package:postino/core/data/sync/settings_backend_factory.dart';
import 'package:postino/core/data/sync/settings_envelope.dart';
import 'package:postino/core/data/sync/sync_key.dart';
import 'package:postino/core/domain/result.dart';

import '../../../support/fake_platform.dart';
import '../../../support/fake_s3.dart';
import '../../../support/fake_settings_backend.dart';

final _space = s3Access.bucket.space;

class _Device(final FakeS3 s3, final SyncKey? _key) {
  final db = PostinoDatabase.inMemory();
  final keychain = FakeSecureStore();
  final clock = FakeClock(DateTime.utc(2026, 12, 31, 9));
  late final settings = DeviceSettingsStore(db);
  late final labels = AutoLabelsStore(db, clock);
  late final _backend = newSettingsBackend(_space, keychain, s3.client, clock);
  late final sync = SettingsSync(
    db,
    settings,
    clock,
    FakeConnectivity(),
    keysWith(_key),
    keychain,
    AccountsLock(),
    backendFor: (_) => _backend,
  );

  Future<Failure?> outcome() async => (await sync.watchStatus().first)[_space.id]?.failure;
}

void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  late FakeS3 s3;
  final devices = <_Device>[];

  /// A device with one voce of its own to upload.
  Future<_Device> device(String account, {SyncKey? key}) async {
    final d = _Device(s3, key);
    devices.add(d);
    await S3Credentials(s3Access).write(d.keychain, _space.id);
    await d.settings.setSyncSpace(_space);
    await d.labels.setAutomatic(account, 'L', automatic: true);
    return d;
  }

  setUp(() => s3 = FakeS3());
  tearDown(() async {
    for (final d in devices) {
      await d.sync.stop();
      await d.db.close();
    }
    devices.clear();
  });

  Set<String> inFile([SyncKey? key]) {
    final json = (openSettings(s3.file!, key ?? testSyncKey) as OpenedCopy).json;
    return ((jsonDecode(json) as Map<String, dynamic>)['entries'] as Map<String, dynamic>).keys.toSet();
  }

  test('a device that writes between the read and the write of another: both voci are in the file', () async {
    final a = await device('a1', key: testSyncKey);
    final b = await device('b1', key: testSyncKey);
    s3.beforeWrite = b.sync.syncNow;
    await a.sync.syncNow();
    expect(await a.outcome(), isNull);
    expect(inFile(), {'auto_labels/a1', 'auto_labels/b1'});
    expect('${s3.file}', isNot(contains(s3Access.secretAccessKey)));
  });

  test('a file that never stops changing: a few tries, then the voci wait', () async {
    final a = await device('a1', key: testSyncKey);
    s3.put(sealedWith({'schemaVersion': 3, 'entries': <String, Object?>{}}));
    Future<void> again() async => s3
      ..put(s3.file)
      ..beforeWrite = again;
    s3.beforeWrite = again;
    await a.sync.syncNow();
    expect(await a.outcome(), isA<SettingsConflictFailure>());
    expect(s3.requests.where((r) => r.method == 'PUT'), hasLength(4));
  });

  test('two devices without a key create the file at once: the second asks to be paired', () async {
    final a = await device('a1');
    final b = await device('b1');
    s3.beforeWrite = b.sync.syncNow;
    await a.sync.syncNow();
    expect(await a.outcome(), isA<SyncNotPairedFailure>());
    final code = (await b.sync.pairingCode())!;
    expect(await a.sync.pair(code), isA<Ok<void>>());
    await a.sync.syncNow();
    expect(inFile(SyncKey.fromCode(code)), {'auto_labels/a1', 'auto_labels/b1'});
  });

  test(
    'the second write of the same second is refused before its condition: it waits, then asks to be paired',
    () async {
      final a = await device('a1');
      final b = await device('b1');
      s3.beforeWrite = () async {
        await b.sync.syncNow();
        s3.limited = 1;
      };
      await a.sync.syncNow();
      expect(s3.limited, 0);
      expect(await a.outcome(), isA<SyncNotPairedFailure>());
    },
  );

  test('a file in clear is refused by a device without a key', () async {
    const plain = '{"schemaVersion": 2, "entries": {}}';
    s3.put(plain);
    final a = await device('a1');
    await a.sync.syncNow();
    expect(await a.outcome(), isA<IntegrityFailure>());
    expect(s3.file, plain);
  });
}
