// The Impostazioni di Postino synced between devices through one file (#124, ADR 0016):
// two in-memory databases, one shared fake backend standing for the file on Drive.
import 'dart:async';
import 'dart:convert';

import 'package:drift/drift.dart' show Value, driftRuntimeOptions;
import 'package:flutter_test/flutter_test.dart';
import 'package:postino/core/data/accounts_lock.dart';
import 'package:postino/core/data/auto_labels_store.dart';
import 'package:postino/core/data/device_settings_store.dart';
import 'package:postino/core/data/postino_database.dart';
import 'package:postino/core/data/settings_sync.dart';
import 'package:postino/core/data/snooze_store.dart';
import 'package:postino/core/data/swipe_actions_store.dart';
import 'package:postino/core/domain/result.dart';
import 'package:postino/core/domain/settings_document.dart';
import 'package:postino/core/domain/snoozed.dart';
import 'package:postino/core/domain/swipe_actions.dart';
import 'package:postino/core/domain/sync_space.dart';
import 'package:postino/core/domain/sync_status.dart';

import '../../support/fake_platform.dart';
import '../../support/fake_settings_backend.dart';

/// One device: its database, its Impostazioni and its sync, on the file in [backend].
class _Device(
  final FakeSettingsBackend backend,
  final FakeClock clock, {
  final Duration stopWait = const Duration(seconds: 5),
}) {
  final db = PostinoDatabase.inMemory();
  final connectivity = FakeConnectivity();
  // Paired: the shared key.
  late final keys = keysWith(testSyncKey);
  late final settings = DeviceSettingsStore(db);
  late final labels = AutoLabelsStore(db, clock);
  late final swipes = SwipeActionsStore(db, clock);
  late final sync = SettingsSync(
    db,
    settings,
    clock,
    connectivity,
    keys,
    FakeSecureStore(),
    AccountsLock(),
    backendFor: (_) => backend,
    stopWait: stopWait,
  );

  Future<int> dirty() => db.postinoSettingsDao.watchDirty().first;
}

/// Lets the cycles a trigger started run to the end.
Future<void> _settled() => pumpEventQueue(times: 200);

void main() {
  late FakeSettingsBackend file;
  late FakeClock clock;
  late _Device a;
  late _Device b;
  // Two devices: two databases on purpose.
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  setUp(() async {
    file = FakeSettingsBackend();
    clock = FakeClock(DateTime.utc(2026, 11, 5, 9));
    a = _Device(file, clock);
    b = _Device(file, clock);
    await a.settings.setSyncSpace(testSpace);
    await b.settings.setSyncSpace(testSpace);
  });
  tearDown(() async {
    await a.sync.stop();
    await b.sync.stop();
    await a.db.close();
    await b.db.close();
  });

  void tick() => clock.advance(const Duration(seconds: 1));

  test('a change on one device reaches the other: the Etichette automatiche of an Account', () async {
    await a.labels.setAutomatic('a1', 'L1', automatic: true);
    await a.sync.syncNow();
    await b.sync.syncNow();
    expect(await b.labels.watch('a1').first, {
      'L1': (automatic: true, description: null, activatedAt: DateTime.utc(2026, 11, 5, 9).millisecondsSinceEpoch),
    });
    expect(await a.dirty(), 0);
    expect(await b.dirty(), 0);
  });

  test('the Azioni of the swipes sync under the closed list prefix, the same for every Account', () async {
    await a.swipes.set(SwipeDirection.left, SwipeAction.delete);
    await a.sync.syncNow();
    expect(file.entries().keys, ['swipe/left']);
    await b.sync.syncNow();
    expect(await b.swipes.watch().first, (
      left: SwipeAction.delete,
      right: SwipeAction.markRead,
      up: SwipeAction.star,
      down: SwipeAction.delete,
    ));
    // Removing an Account leaves them alone.
    tick();
    await b.db.postinoSettingsDao.tombstoneAccount('a1', at: clock.now());
    await b.sync.syncNow();
    await a.sync.syncNow();
    expect(await a.swipes.watch().first, (
      left: SwipeAction.delete,
      right: SwipeAction.markRead,
      up: SwipeAction.star,
      down: SwipeAction.delete,
    ));
  });

  test('concurrent edits: on the same voce the last wins, on different voci both stay', () async {
    await a.labels.setAutomatic('a1', 'L1', automatic: true);
    await a.labels.setAutomatic('a2', 'X', automatic: true);
    tick();
    await b.labels.setAutomatic('a1', 'L2', automatic: true);
    await b.labels.setAutomatic('a3', 'Y', automatic: true);
    for (final d in [a, b, a]) {
      await d.sync.syncNow();
    }
    for (final d in [a, b]) {
      expect(await d.labels.watch('a1').first, {
        'L2': (
          automatic: true,
          description: null,
          activatedAt: DateTime.utc(2026, 11, 5, 9, 0, 1).millisecondsSinceEpoch,
        ),
      });
      expect((await d.labels.watch('a2').first).keys, ['X']);
      expect((await d.labels.watch('a3').first).keys, ['Y']);
    }
  });

  test('two devices that migrated the same voce with different values converge on the first uploaded', () async {
    for (final (d, v) in [(a, '{"A":1}'), (b, '{"B":1}')]) {
      await d.db
          .into(d.db.postinoSettings)
          .insert(
            PostinoSettingsCompanion.insert(
              key: 'auto_labels/x',
              value: Value(v),
              updatedAt: 0,
              deviceId: '',
              dirty: true,
            ),
          );
    }
    for (final d in [a, b, a]) {
      await d.sync.syncNow();
    }
    for (final d in [a, b]) {
      expect((await d.db.postinoSettingsDao.entries()).single.value, '{"A":1}');
      expect(await d.dirty(), 0);
    }
    final attempts = file.writeAttempts;
    for (final d in [b, a, b]) {
      await d.sync.syncNow();
    }
    expect(file.writeAttempts, attempts);
  });

  test('removing an Account writes tombstones that an older copy does not bring back', () async {
    await a.labels.setAutomatic('a1', 'L1', automatic: true);
    await a.sync.syncNow();
    await b.sync.syncNow();
    // B edits offline, then A removes the Account later.
    tick();
    await b.labels.setAutomatic('a1', 'L2', automatic: true);
    tick();
    await a.db.postinoSettingsDao.tombstoneAccount('a1', at: clock.now());
    for (final d in [a, b, a, b]) {
      await d.sync.syncNow();
    }
    expect(await a.labels.watch('a1').first, isEmpty);
    expect(await b.labels.watch('a1').first, isEmpty);
    expect(file.entries()['auto_labels/a1'], containsPair('deleted', true));
  });

  test('a momento only another device had goes with its Account', () async {
    tick();
    await SnoozeStore(b.db).set('a1', 't1', Snoozed(until: clock.now()), at: clock.now());
    await SnoozeStore(b.db).set('a2', 't2', Snoozed(until: clock.now()), at: clock.now());
    await a.db.postinoSettingsDao.tombstoneAccount('a1', at: clock.now());
    for (final d in [a, b, a, b]) {
      await d.sync.syncNow();
    }
    expect(await SnoozeStore(b.db).of('a1'), isEmpty);
    expect(await SnoozeStore(b.db).of('a2'), hasLength(1));
    expect(file.entries()['snooze/a1/t1'], containsPair('deleted', true));
    final writes = file.writes;
    await a.sync.syncNow();
    expect(file.writes, writes, reason: 'settled');
  });

  test('the Impostazioni del dispositivo and voci outside the closed list never reach the file', () async {
    await a.settings.setSidebarExpanded(expanded: true);
    await a.db.postinoSettingsDao.write('local/x', '1', at: clock.now());
    await a.labels.setAutomatic('a1', 'L1', automatic: true);
    await a.sync.syncNow();
    expect(file.entries().keys, ['auto_labels/a1']);
    expect(jsonEncode(file.entries()), isNot(contains('sidebar')));
    expect(jsonEncode(file.entries()), isNot(contains('sync_space')));
  });

  test('offline the local edits stay dirty and upload when the network returns', () async {
    a.sync.start();
    a.connectivity.online = false;
    await pumpEventQueue();
    await a.labels.setAutomatic('a1', 'L1', automatic: true);
    clock.advance(settingsDebounce);
    await a.sync.syncNow();
    expect(file.writes, 0);
    expect(await a.dirty(), 1);

    a.connectivity.online = true;
    await _settled();
    expect(file.entries().keys, ['auto_labels/a1']);
    expect(await a.dirty(), 0);
  });

  test('a failed read leaves the voci dirty and writes nothing', () async {
    await a.labels.setAutomatic('a1', 'L1', automatic: true);
    file.readFailure = const DriveScopeFailure();
    await a.sync.syncNow();
    expect((file.writeAttempts, await a.dirty()), (0, 1));
  });

  test(
    'the last cycle\'s outcome, by space: failed with its reason, then synced at the clock\'s time (#317)',
    () async {
      Future<SyncStatus?> status() async => (await a.sync.watchStatus().first)[testSpace.id];
      expect(await status(), isNull, reason: 'nothing before the first cycle');

      const disabled = UnexpectedFailure('Drive: HTTP 403 accessNotConfigured');
      file.readFailure = disabled;
      await a.sync.syncNow();
      expect(await status(), const SyncStatus(failure: disabled, failures: 1));

      await a.labels.setAutomatic('a1', 'L1', automatic: true);
      file
        ..readFailure = null
        ..writeFailure = const DriveScopeFailure();
      await a.sync.syncNow();
      expect(await status(), const SyncStatus(failure: DriveScopeFailure(), failures: 2));

      file.writeFailure = null;
      await a.sync.syncNow();
      expect(await status(), SyncStatus(syncedAt: clock.now()));
    },
  );

  test('a file that cannot be read is a failed cycle too', () async {
    file.file = '{"postinoEncrypted": 1}';
    await a.sync.syncNow();
    expect((await a.sync.watchStatus().first)[testSpace.id]?.failure, isA<UnexpectedFailure>());
  });

  test('a cycle that throws is a failed cycle, and the next one can go through', () async {
    file.readThrows = StateError('boom');
    await a.sync.syncNow();
    expect(
      (await a.sync.watchStatus().first)[testSpace.id],
      isA<SyncStatus>()
          .having((s) => s.running, 'running', isFalse)
          .having((s) => s.failure, 'failure', isA<UnexpectedFailure>()),
    );
    file.readThrows = null;
    await a.sync.syncNow();
    expect((await a.sync.watchStatus().first)[testSpace.id], SyncStatus(syncedAt: clock.now()));
  });

  test('a failed upload keeps the voci dirty for the next cycle', () async {
    await a.labels.setAutomatic('a1', 'L1', automatic: true);
    file.writeFailure = const OfflineFailure();
    await a.sync.syncNow();
    expect(file.writeAttempts, 1);
    expect(file.file, isNull);
    expect(await a.dirty(), 1);
    file.writeFailure = null;
    await a.sync.syncNow();
    expect(file.writeAttempts, 2);
    expect(file.entries().keys, ['auto_labels/a1']);
    expect(await a.dirty(), 0);
  });

  test('syncNow while a cycle runs: never two at once, then exactly one more cycle', () async {
    final gate = file.readGate = Completer<void>();
    final calls = [for (var i = 0; i < 4; i++) a.sync.syncNow()];
    await pumpEventQueue();
    expect(file.reads, 1);
    gate.complete();
    await Future.wait(calls);
    expect((file.reads, file.maxInFlight), (2, 1));
  });

  test('stop does not wait forever for a cycle that never ends', () async {
    file.readGate = Completer<void>();
    final hung = _Device(file, clock, stopWait: const Duration(milliseconds: 50));
    await hung.settings.setSyncSpace(testSpace);
    unawaited(hung.sync.syncNow());
    await pumpEventQueue();
    await hung.sync.stop().timeout(const Duration(seconds: 5));
    await hung.db.close();
  });

  test('a file from a newer Postino is read but never overwritten', () async {
    final newer = sealedWith({
      'schemaVersion': settingsSchemaVersion + 1,
      'entries': {
        'auto_labels/a1': {
          'value': {
            'L1': {'automatic': true},
          },
          'updatedAt': 1,
          'deviceId': 'z',
          'deleted': false,
        },
      },
    });
    file.file = newer;
    await a.sync.syncNow();
    expect(
      (await a.sync.watchStatus().first)[testSpace.id],
      SyncStatus(syncedAt: clock.now()),
      reason: 'nothing to upload',
    );
    await a.labels.setAutomatic('a2', 'X', automatic: true);
    await a.sync.syncNow();
    expect(
      (await a.sync.watchStatus().first)[testSpace.id]?.failure,
      isA<UnexpectedFailure>(),
      reason: 'the voce here waits for an update: not a success (#317)',
    );
    // Without an activation in the file: active since the voce was written (its updatedAt).
    expect(await a.labels.watch('a1').first, {'L1': (automatic: true, description: null, activatedAt: 1)});
    expect(file.file, newer);
    expect(file.writes, 0);
    expect(await a.dirty(), 1);
  });

  test(
    'the space is reached once a cycle goes through, not before, and no longer once disconnected (ADR 0026)',
    () async {
      file.readFailure = const SyncNotPairedFailure();
      await a.sync.syncNow();
      expect(await a.settings.syncSpaceReached(), isFalse);
      file.readFailure = null;
      await a.sync.syncNow();
      expect(await a.settings.syncSpaceReached(), isTrue);
      await a.settings.setSyncSpace(null);
      await a.settings.setSyncSpace(testSpace);
      expect(await a.settings.syncSpaceReached(), isFalse);
    },
  );

  test('moving to another space brings there every voce here, the ones already uploaded too', () async {
    final other = FakeSettingsBackend();
    const next = SyncSpace(SyncService.drive, 'other@gmail.com');
    final sync = SettingsSync(
      a.db,
      a.settings,
      clock,
      a.connectivity,
      a.keys,
      FakeSecureStore(),
      AccountsLock(),
      backendFor: (space) => space == next ? other : file,
    );
    await a.labels.setAutomatic('a1', 'L1', automatic: true);
    await sync.syncNow();
    expect(await a.dirty(), 0);
    await a.settings.setSyncSpace(next);
    await sync.syncNow();
    expect(other.entries().keys, ['auto_labels/a1']);
  });

  test('without a space nothing is read or written', () async {
    await a.settings.setSyncSpace(null);
    await a.labels.setAutomatic('a1', 'L1', automatic: true);
    await a.sync.syncNow();
    expect((file.reads, file.writes), (0, 0));
  });

  test(
    'started, it syncs at once, after the local writes pause, on the poll and when the space is connected',
    () async {
      await a.settings.setSyncSpace(null);
      a.sync.start();
      await pumpEventQueue();
      expect(file.reads, 0);

      await a.settings.setSyncSpace(testSpace);
      await _settled();
      expect(file.reads, 1);

      await a.labels.setAutomatic('a1', 'L1', automatic: true);
      await pumpEventQueue();
      expect(file.writes, 0);
      clock.advance(settingsDebounce);
      await _settled();
      expect(file.writes, 1);

      await b.labels.setAutomatic('a2', 'X', automatic: true);
      await b.sync.syncNow();
      clock.advance(settingsPollEvery);
      await _settled();
      expect((await a.labels.watch('a2').first).keys, ['X']);
    },
  );
}
