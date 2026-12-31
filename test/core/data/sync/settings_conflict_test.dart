// Two devices on the same file in Dropbox (#461, ADR 0026): a write in between never loses a voce, and a file in clear
// is refused.
import 'dart:convert';

import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:flutter_test/flutter_test.dart';
import 'package:postino/core/data/accounts_lock.dart';
import 'package:postino/core/data/auto_labels_store.dart';
import 'package:postino/core/data/device_settings_store.dart';
import 'package:postino/core/data/oauth/oauth_tokens.dart';
import 'package:postino/core/data/postino_database.dart';
import 'package:postino/core/data/settings_sync.dart';
import 'package:postino/core/data/sync/settings_backend_factory.dart';
import 'package:postino/core/data/sync/settings_envelope.dart';
import 'package:postino/core/data/sync/sync_key.dart';
import 'package:postino/core/domain/result.dart';
import 'package:postino/core/domain/sync_space.dart';

import '../../../support/fake_dropbox.dart';
import '../../../support/fake_platform.dart';
import '../../../support/fake_settings_backend.dart';

const _space = SyncSpace(SyncService.dropbox, 'ada@dropbox.example');

class _Device(final FakeDropbox dropbox, final FakeClock clock, final SyncKey? _key) {
  final db = PostinoDatabase.inMemory();
  final keychain = FakeSecureStore();
  late final keys = keysWith(_key);
  late final settings = DeviceSettingsStore(db);
  late final labels = AutoLabelsStore(db, clock);
  late final _backend = newSettingsBackend(_space, keychain, dropbox.client, clock);
  late final sync = SettingsSync(
    db,
    settings,
    clock,
    FakeConnectivity(),
    keys,
    keychain,
    AccountsLock(),
    backendFor: (_) => _backend,
  );

  Future<Failure?> outcome() async => (await sync.watchStatus().first)[_space.id]?.failure;
  Future<Set<String>> labelsOf(String account) async => (await labels.watch(account).first).keys.toSet();
  Future<int> dirty() => db.postinoSettingsDao.watchDirty().first;
}

void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  late FakeDropbox dropbox;
  late FakeClock clock;
  final devices = <_Device>[];

  Future<_Device> device({SyncKey? key}) async {
    final d = _Device(dropbox, clock, key);
    devices.add(d);
    await OAuthTokens(access: 'sl.a', refresh: 'r', expiresAt: DateTime.utc(2030)).write(d.keychain, _space.id);
    await d.settings.setSyncSpace(_space);
    return d;
  }

  setUp(() {
    dropbox = FakeDropbox();
    clock = FakeClock(DateTime.utc(2026, 12, 31, 9));
  });
  tearDown(() async {
    for (final d in devices) {
      await d.sync.stop();
      await d.db.close();
    }
    devices.clear();
  });

  Set<String> inFile([SyncKey? key]) {
    final json = (openSettings(dropbox.file!, key ?? testSyncKey) as OpenedCopy).json;
    return ((jsonDecode(json) as Map<String, dynamic>)['entries'] as Map<String, dynamic>).keys.toSet();
  }

  test('a device that writes between the read and the write of another: both voci are in the file', () async {
    final a = await device(key: testSyncKey);
    final b = await device(key: testSyncKey);
    await a.labels.setAutomatic('a1', 'A', automatic: true);
    await b.labels.setAutomatic('b1', 'B', automatic: true);
    dropbox.beforeUpload = b.sync.syncNow;
    await a.sync.syncNow();
    expect(inFile(), {'auto_labels/a1', 'auto_labels/b1'});
    expect(await a.outcome(), isNull);
    expect(await a.dirty(), 0);
    expect(await a.labelsOf('b1'), {'B'}, reason: 'merged from the file of the other');
    await b.sync.syncNow();
    expect(await b.labelsOf('a1'), {'A'});
  });

  test('a file that never stops changing: a few tries, then the voci wait for the next cycle', () async {
    final a = await device(key: testSyncKey);
    dropbox.put(sealedWith({'schemaVersion': 3, 'entries': <String, Object?>{}}));
    await a.labels.setAutomatic('a1', 'A', automatic: true);
    Future<void> again() async {
      dropbox
        ..put(dropbox.file)
        ..beforeUpload = again;
    }

    dropbox.beforeUpload = again;
    await a.sync.syncNow();
    expect(await a.outcome(), isA<SettingsConflictFailure>());
    expect(dropbox.uploads, hasLength(4));
    expect(await a.dirty(), greaterThan(0));

    dropbox.beforeUpload = null;
    await a.sync.syncNow();
    expect(await a.outcome(), isNull);
    expect(inFile(), {'auto_labels/a1'});
  });

  test('two devices without a key create the file at once: the second asks to be paired and keeps no key', () async {
    final a = await device();
    final b = await device();
    await a.labels.setAutomatic('a1', 'A', automatic: true);
    await b.labels.setAutomatic('b1', 'B', automatic: true);
    dropbox.beforeUpload = b.sync.syncNow;
    await a.sync.syncNow();
    expect(await a.outcome(), isA<SyncNotPairedFailure>());
    expect(await a.sync.pairingCode(), isNull);

    final code = (await b.sync.pairingCode())!;
    expect(await a.sync.pair(code), isA<Ok<void>>());
    await a.sync.syncNow();
    expect(inFile(SyncKey.fromCode(code)), {'auto_labels/a1', 'auto_labels/b1'});
  });

  test('«Rigenera la chiave» while another device writes: its voci are kept, under the new key', () async {
    final a = await device(key: testSyncKey);
    final b = await device(key: testSyncKey);
    await b.labels.setAutomatic('b1', 'B', automatic: true);
    dropbox.beforeUpload = b.sync.syncNow;
    expect(await a.sync.regenerateKey(), isA<Ok<void>>());
    final code = (await a.sync.pairingCode())!;
    expect(code, isNot(testSyncKey.code));
    expect(inFile(SyncKey.fromCode(code)), {'auto_labels/b1'});
  });

  test('the file deleted by the user comes back from a paired device, with its voci and the same key', () async {
    final a = await device(key: testSyncKey);
    await a.labels.setAutomatic('a1', 'A', automatic: true);
    await a.sync.syncNow();
    dropbox.put(null);
    await a.sync.syncNow();
    expect(inFile(), {'auto_labels/a1'});
  });

  group('a file in clear', () {
    final plain = jsonEncode({
      'schemaVersion': 2,
      'entries': {
        'auto_labels/evil': {
          'value': {
            'L': {'from': 1},
          },
          'updatedAt': 9999999999999,
          'deviceId': 'x',
          'deleted': false,
        },
      },
    });

    test('is refused by a device without a key: nothing applied, nothing written, no key made', () async {
      dropbox.put(plain);
      final a = await device();
      await a.labels.setAutomatic('a1', 'A', automatic: true);
      await a.sync.syncNow();
      expect(await a.outcome(), isA<IntegrityFailure>());
      expect(dropbox.file, plain);
      expect(await a.sync.pairingCode(), isNull);
      expect(await a.db.postinoSettingsDao.read('auto_labels/evil'), isNull);
    });

    test('is replaced, unread, only when the user chooses «Rigenera la chiave»', () async {
      dropbox.put(plain);
      final a = await device();
      await a.labels.setAutomatic('a1', 'A', automatic: true);
      expect(await a.sync.regenerateKey(), isA<Ok<void>>());
      expect(inFile(SyncKey.fromCode((await a.sync.pairingCode())!)), {'auto_labels/a1'});
    });

    test('is replaced by a device with a key, which takes nothing of it', () async {
      dropbox.put(plain);
      final a = await device(key: testSyncKey);
      await a.labels.setAutomatic('a1', 'A', automatic: true);
      await a.sync.syncNow();
      expect(inFile(), {'auto_labels/a1'});
    });
  });
}
