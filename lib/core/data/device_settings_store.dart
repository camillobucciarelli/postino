import 'dart:convert';

import 'package:flutter/foundation.dart' show listEquals;
import 'package:injectable/injectable.dart';

import '../domain/notification_action.dart';
import '../domain/notification_labels.dart';
import '../domain/settings_repository.dart';
import '../domain/sync_space.dart';
import 'postino_database.dart';

/// Where a Postino before ADR 0026 kept the id of the Account the sync ran on: read only by `SyncSpaceMigration`.
const legacySyncAccountKey = 'settings_sync_account';

@LazySingleton(as: SettingsRepository)
class DeviceSettingsStore(final PostinoDatabase _db) implements SettingsRepository {
  static const _sidebar = 'sidebar_expanded';
  static const _collapsedAccounts = 'drawer_collapsed_accounts';
  static const _listWidth = 'list_width';
  static const _launchAtLogin = 'launch_at_login';
  static const _immediateNotifications = 'immediate_notifications';
  static const _notificationsAsked = 'notifications_asked';
  static const _syncSpace = 'sync_space';
  static const _syncSpaceReached = 'sync_space_reached';
  static const _firstAction = 'notification_action_first';
  static const _secondAction = 'notification_action_second';
  static const _deletesCopiedCode = 'deletes_copied_code';
  static const _none = 'none';
  static const _labels = 'notification_labels:';
  static const _labelsOff = 'notification_labels_off:';

  @override
  Future<bool?> sidebarExpanded() => _bool(_sidebar);

  @override
  Future<void> setSidebarExpanded({required bool? expanded}) =>
      _db.deviceSettingsDao.write(_sidebar, expanded?.toString());

  @override
  Future<Set<String>> collapsedAccounts() async =>
      // A value that is not a list of ids: every Account open, never a drawer without Accounts.
      _ids(await _db.deviceSettingsDao.read(_collapsedAccounts)) ?? const {};

  @override
  Future<void> setCollapsedAccounts(Set<String> accountIds) =>
      _db.deviceSettingsDao.write(_collapsedAccounts, jsonEncode(accountIds.toList()));

  @override
  Future<double?> listWidth() async {
    final v = await _db.deviceSettingsDao.read(_listWidth);
    return v == null ? null : double.tryParse(v);
  }

  @override
  Future<void> setListWidth(double width) => _db.deviceSettingsDao.write(_listWidth, width.toString());

  @override
  Future<bool?> launchAtLogin() => _bool(_launchAtLogin);

  @override
  Future<void> setLaunchAtLogin({required bool enabled}) =>
      _db.deviceSettingsDao.write(_launchAtLogin, enabled.toString());

  @override
  Future<bool?> immediateNotifications() => _bool(_immediateNotifications);

  @override
  Future<void> setImmediateNotifications({required bool enabled}) =>
      _db.deviceSettingsDao.write(_immediateNotifications, enabled.toString());

  @override
  Future<bool> notificationsAsked() async => await _bool(_notificationsAsked) ?? false;

  @override
  Future<void> setNotificationsAsked() => _db.deviceSettingsDao.write(_notificationsAsked, 'true');

  @override
  Future<SyncSpace?> syncSpace() async => SyncSpace.parse(await _db.deviceSettingsDao.read(_syncSpace));

  @override
  Stream<SyncSpace?> watchSyncSpace() => _db.deviceSettingsDao.watch(_syncSpace).map(SyncSpace.parse);

  @override
  Future<void> setSyncSpace(SyncSpace? space) => _db.transaction(() async {
    await _db.deviceSettingsDao.write(_syncSpace, space?.id);
    if (space == null) await _db.deviceSettingsDao.write(_syncSpaceReached, null);
    // Any choice made here, the migration's too, takes the place of the Account of an older Postino.
    await _db.deviceSettingsDao.write(legacySyncAccountKey, null);
  });

  @override
  Future<bool> syncSpaceReached() async {
    final space = await syncSpace();
    return space != null && await _db.deviceSettingsDao.read(_syncSpaceReached) == space.id;
  }

  @override
  Future<void> setSyncSpaceReached(SyncSpace space) => _db.transaction(() async {
    if (await syncSpace() != space || await syncSpaceReached()) return;
    await _db.deviceSettingsDao.write(_syncSpaceReached, space.id);
  });

  @override
  Future<NotificationActions> notificationActions() async => (
    first: await _action(_firstAction, notificationActionsDefault.first),
    second: await _action(_secondAction, notificationActionsDefault.second),
  );

  @override
  Future<void> setNotificationActions(NotificationActions actions) async {
    await _db.deviceSettingsDao.write(_firstAction, actions.first?.name ?? _none);
    await _db.deviceSettingsDao.write(_secondAction, actions.second?.name ?? _none);
  }

  @override
  Future<bool> deletesCopiedCode() async => _parse(await _db.deviceSettingsDao.read(_deletesCopiedCode)) ?? true;

  @override
  Stream<bool> watchDeletesCopiedCode() =>
      _db.deviceSettingsDao.watch(_deletesCopiedCode).map((v) => _parse(v) ?? true);

  @override
  Future<void> setDeletesCopiedCode({required bool enabled}) =>
      _db.deviceSettingsDao.write(_deletesCopiedCode, enabled.toString());

  @override
  Future<Set<String>> notificationLabels(String accountId) async =>
      _ids(await _db.deviceSettingsDao.read('$_labels$accountId')) ?? notificationLabelsDefault;

  @override
  Stream<Set<String>> watchNotificationLabels(String accountId) =>
      _db.deviceSettingsDao.watch('$_labels$accountId').map((v) => _ids(v) ?? notificationLabelsDefault);

  @override
  Future<void> setNotificationLabel(String accountId, String labelId, {required bool enabled}) =>
      // One transaction: two switches flipped quickly do not lose each other.
      _db.transaction(() async {
        final on = await notificationLabels(accountId);
        await _writeIds('$_labels$accountId', enabled ? {...on, labelId} : on.difference({labelId}));
        // A log, only appended to: what a cleanup read stays at its head. One switched on again is left in it, and
        // cleaning it removes nothing.
        if (enabled) return;
        await _writeIds('$_labelsOff$accountId', [...await turnedOffNotificationLabels(accountId), labelId]);
      });

  @override
  Future<List<String>> turnedOffNotificationLabels(String accountId) async =>
      _list(await _db.deviceSettingsDao.read('$_labelsOff$accountId')) ?? const [];

  @override
  Future<void> forgetTurnedOffNotificationLabels(String accountId, List<String> cleaned) => _db.transaction(() async {
    final off = await turnedOffNotificationLabels(accountId);
    if (!listEquals(off.take(cleaned.length).toList(), cleaned)) return;
    await _writeIds('$_labelsOff$accountId', off.skip(cleaned.length));
  });

  Future<void> _writeIds(String key, Iterable<String> ids) =>
      _db.deviceSettingsDao.write(key, jsonEncode(ids.toList()));

  /// The list of ids [value] holds; null while missing or not one.
  static Set<String>? _ids(String? value) => _list(value)?.toSet();

  static List<String>? _list(String? value) {
    try {
      return value == null ? null : [...(jsonDecode(value) as List).cast<String>()];
    } on Object {
      return null;
    }
  }

  /// The Azione kept at [key]: [fallback] while missing or unknown, null for «Nessuna».
  Future<NotificationAction?> _action(String key, NotificationAction fallback) async {
    final raw = await _db.deviceSettingsDao.read(key);
    if (raw == _none) return null;
    return NotificationAction.choices.asNameMap()[raw] ?? fallback;
  }

  Future<bool?> _bool(String key) async => _parse(await _db.deviceSettingsDao.read(key));

  static bool? _parse(String? value) => switch (value) {
    'true' => true,
    'false' => false,
    _ => null,
  };
}
