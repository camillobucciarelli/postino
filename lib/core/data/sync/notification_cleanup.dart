import 'package:flutter/foundation.dart';
import 'package:injectable/injectable.dart';

import '../../domain/message.dart';
import '../../domain/notification_labels.dart';
import '../../domain/notifications.dart';
import '../../domain/settings_repository.dart';
import '../daos/messages_dao_notifications.dart';
import '../postino_database.dart';
import '../snooze_store.dart';
import 'new_mail_notifier.dart' show notificationWithin, returnedNotificationId;

/// Removes the notifications that no longer hold anything to read (#238): a message's, once it is no longer unread in
/// an Etichetta that notifies (#413: read, moved or deleted, elsewhere or here, or the Etichetta switched off),
/// whatever the rest of its Conversazione; the Account's group
/// summary follows. Cancelling a notification not shown is harmless, so no record of them is kept: the rule holds after
/// a restart and from any isolate (#212).
@lazySingleton
class NotificationCleanup(
  final PostinoDatabase _db,
  final Notifications _notifications,
  final SettingsRepository _settings,
) {
  /// After [messageIds] changed (or went): their notification goes if they are no longer one to notify.
  /// [conversationIds]: [conversationsOf] them before they went, for the notification of their return (#443).
  Future<void> clean(String accountId, Set<String> messageIds, {Set<String> conversationIds = const {}}) =>
      _safely(accountId, () => _clean(accountId, messageIds, conversationIds: conversationIds));

  /// The Conversazioni of [messageIds] stored here; empty if they cannot be read.
  Future<Set<String>> conversationsOf(String accountId, Set<String> messageIds) async {
    var found = <String>{};
    await _safely(accountId, () async => found = await _conversationsOf(accountId, messageIds));
    return found;
  }

  Future<Set<String>> _conversationsOf(String accountId, Set<String> messageIds) async => {
    for (final id in messageIds) ?await _db.messagesDao.conversationOf(accountId, id),
  };

  /// The messages that may have a notification now: unread in an Etichetta that notifies, or did until a switch off
  /// not yet cleaned. Read before a sync redone from scratch, which says nothing of what changed; empty if it cannot
  /// be read.
  Future<Set<String>> notifiable(String accountId) async {
    var found = <String>{};
    await _safely(accountId, () async {
      found = await _db.messagesDao.unreadWithLabels(accountId, {
        ...await _settings.notificationLabels(accountId),
        ...await _settings.turnedOffNotificationLabels(accountId),
      });
    });
    return found;
  }

  /// After the Conversazione [conversationId] was read here: clean all its messages.
  Future<void> cleanConversation(String accountId, String conversationId) =>
      _safely(accountId, () async => _clean(accountId, await _db.messagesDao.messagesOf(accountId, conversationId)));

  /// At a sync: the notifications of the Conversazioni that came back (#443) with nothing left to read, the ones whose
  /// messages went included.
  Future<void> cleanReturned(String accountId) => _safely(accountId, () async {
    final read = await _readReturned(accountId, [
      for (final MapEntry(:key, :value) in (await SnoozeStore(_db).of(accountId)).entries)
        if (value.returnedAt != null) key,
    ]);
    if (read.isNotEmpty) await _notifications.cancel(accountId, read).timeout(notificationWithin);
  });

  /// Of [conversationIds], the notifications of a return with no message to read in the posta in arrivo.
  Future<Set<String>> _readReturned(String accountId, Iterable<String> conversationIds) async {
    final read = <String>{};
    if (conversationIds.isEmpty) return read;
    // None once the posta in arrivo of the Account does not notify any more.
    final chosen = (await _settings.notificationLabels(accountId)).toSet().intersection(const {inboxLabelId});
    for (final id in conversationIds) {
      final unread = await _db.messagesDao.unreadLabels(accountId, await _db.messagesDao.messagesOf(accountId, id));
      if (!unread.values.any((l) => notifiesIn(l, chosen))) read.add(returnedNotificationId(id));
    }
    return read;
  }

  /// At a sync: the notifications of the Etichette switched off since the last one go.
  Future<void> cleanTurnedOff(String accountId) => _safely(accountId, () async {
    final off = await _settings.turnedOffNotificationLabels(accountId);
    if (off.isEmpty) return;
    await _clean(accountId, await _db.messagesDao.unreadWithLabels(accountId, off.toSet()));
    // Only once the OS cancelled: a failure leaves them for the next sync.
    await _settings.forgetTurnedOffNotificationLabels(accountId, off);
  });

  Future<void> _clean(String accountId, Set<String> messageIds, {Set<String> conversationIds = const {}}) async {
    if (messageIds.isEmpty) return;
    final chosen = await _settings.notificationLabels(accountId);
    final unread = await _db.messagesDao.unreadLabels(accountId, messageIds);
    final kept = {
      for (final MapEntry(:key, :value) in unread.entries)
        if (notifiesIn(value, chosen)) key,
    };
    final conversations = {...conversationIds, ...await _conversationsOf(accountId, messageIds)};
    await _notifications
        .cancel(accountId, {...messageIds.difference(kept), ...await _readReturned(accountId, conversations)})
        .timeout(notificationWithin);
  }

  /// A failed cleanup leaves notifications behind, never stops the sync.
  static Future<void> _safely(String accountId, Future<void> Function() clean) async {
    try {
      await clean();
    } on Object catch (e) {
      // The type only: the error may quote the message.
      debugPrint('[notifiche] $accountId: cleanup failed, ${e.runtimeType}');
    }
  }
}
