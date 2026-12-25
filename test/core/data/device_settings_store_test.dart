// Impostazioni del dispositivo (#60): a key/value table, the sidebar choice is the first.

import 'package:flutter_test/flutter_test.dart';
import 'package:postino/core/data/device_settings_store.dart';
import 'package:postino/core/data/postino_database.dart';
import 'package:postino/core/domain/notification_action.dart';
import 'package:postino/core/domain/sync_space.dart';

void main() {
  late PostinoDatabase db;
  late DeviceSettingsStore store;
  setUp(() {
    db = PostinoDatabase.inMemory();
    store = DeviceSettingsStore(db);
  });
  tearDown(() => db.close());

  test('the sidebar choice is null until made, then kept: expanded, icons, cleared', () async {
    expect(await store.sidebarExpanded(), isNull);
    await store.setSidebarExpanded(expanded: true);
    expect(await store.sidebarExpanded(), isTrue);
    await store.setSidebarExpanded(expanded: false);
    expect(await store.sidebarExpanded(), isFalse);
    await store.setSidebarExpanded(expanded: null);
    expect(await store.sidebarExpanded(), isNull);
    expect(await db.select(db.deviceSettings).get(), isEmpty);
  });

  test('the list width is null until chosen, then kept as it was chosen', () async {
    expect(await store.listWidth(), isNull);
    await store.setListWidth(412);
    expect(await store.listWidth(), 412);
    await store.setListWidth(380.5);
    expect(await store.listWidth(), 380.5);
  });

  test('the avvio al login is null until the default or the user chose it (#38)', () async {
    expect(await store.launchAtLogin(), isNull);
    await store.setLaunchAtLogin(enabled: true);
    expect(await store.launchAtLogin(), isTrue);
    await store.setLaunchAtLogin(enabled: false);
    expect(await store.launchAtLogin(), isFalse);
  });

  test('the notifications are not asked until the explanation was shown (#39)', () async {
    expect(await store.notificationsAsked(), isFalse);
    await store.setNotificationsAsked();
    expect(await store.notificationsAsked(), isTrue);
  });

  group('the Spazio di sincronizzazione (ADR 0026)', () {
    const ada = SyncSpace(SyncService.drive, 'ada@gmail.com');
    const bob = SyncSpace(SyncService.drive, 'bob@gmail.com');

    test('is followed, and null turns the sync off', () async {
      final seen = <SyncSpace?>[];
      final sub = store.watchSyncSpace().listen(seen.add);
      addTearDown(sub.cancel);
      await pumpEventQueue();
      await store.setSyncSpace(ada);
      await pumpEventQueue();
      await store.setSyncSpace(null);
      await pumpEventQueue();
      expect(seen, [null, ada, null]);
    });

    test('a choice takes the place of the Account an older Postino synced on', () async {
      await db.deviceSettingsDao.write(legacySyncAccountKey, 'gmail:ada@gmail.com');
      await store.setSyncSpace(null);
      expect(await db.deviceSettingsDao.read(legacySyncAccountKey), isNull);
    });

    test('reached is of the active space only: not of one left meanwhile, nor after a change', () async {
      await store.setSyncSpace(ada);
      await store.setSyncSpaceReached(bob);
      expect(await store.syncSpaceReached(), isFalse);
      await store.setSyncSpaceReached(ada);
      expect(await store.syncSpaceReached(), isTrue);
      await store.setSyncSpace(ada);
      expect(await store.syncSpaceReached(), isTrue, reason: 'connected again');
      await store.setSyncSpace(bob);
      expect(await store.syncSpaceReached(), isFalse);
    });
  });

  test('the Azioni delle notifiche are Archivia and Segna come letto until chosen; «Nessuna» is kept (#211)', () async {
    expect(await store.notificationActions(), (first: NotificationAction.archive, second: NotificationAction.markRead));
    await store.setNotificationActions((first: NotificationAction.delete, second: null));
    expect(await store.notificationActions(), (first: NotificationAction.delete, second: null));
    await store.setNotificationActions((first: null, second: NotificationAction.star));
    expect(await store.notificationActions(), (first: null, second: NotificationAction.star));
  });

  test('an unknown Azione delle notifiche reads as the default of its place', () async {
    await db.deviceSettingsDao.write('notification_action_first', 'forward');
    expect((await store.notificationActions()).first, NotificationAction.archive);
  });

  test('copying a Codice di accesso deletes its message until switched off (#466)', () async {
    final seen = <bool>[];
    final sub = store.watchDeletesCopiedCode().listen(seen.add);
    addTearDown(sub.cancel);
    await pumpEventQueue();
    expect(await store.deletesCopiedCode(), isTrue);
    await store.setDeletesCopiedCode(enabled: false);
    await pumpEventQueue();
    expect(await store.deletesCopiedCode(), isFalse);
    expect(seen, [true, false]);
  });
}
