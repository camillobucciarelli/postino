import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:injectable/injectable.dart';

import '../../domain/account.dart';
import '../../domain/mail_notification.dart';
import '../../domain/message.dart';
import '../../domain/notification_action.dart';
import '../../domain/notification_labels.dart';
import '../../domain/notifications.dart';
import '../../domain/open_conversation.dart';
import '../../domain/settings_repository.dart';
import '../mail_store.dart';
import 'provider_factory.dart' show moveChangesId;

/// The OS answers a notification call within this: the sync waits for them, and a call that never returns would hold
/// the Account's queue for good.
const notificationWithin = Duration(seconds: 15);

/// The id of the notification of a Conversazione that came back (#443): not its message's, which changes on IMAP as the
/// message goes back to the posta in arrivo, after the notification.
String returnedNotificationId(String conversationId) => 'ritorno:$conversationId';

/// Notifies the new mail an incremental sync brings (#39): the unread messages in the Etichette chosen for their
/// Account (#413, the inbox by default) that were not in the database before it, except those of the Conversazione on
/// screen. The initial sync never notifies. One notification per message (#238), in its Account's group.
@lazySingleton
class NewMailNotifier(
  final MailStore _store,
  final Notifications _notifications,
  final OpenConversation _open,
  final SettingsRepository _settings,
) {
  /// The messages of [messages] to notify; read before the batch is applied, which makes them all known.
  /// One moved there by hand is not new: it keeps its id (Gmail, Microsoft) or, on IMAP, where the id changes, its
  /// Message-ID. A message without one, moved by hand, notifies.
  Future<List<Message>> fresh(Account account, List<Message> messages) async {
    final accountId = account.id;
    final chosen = await _settings.notificationLabels(accountId);
    final unknown = [
      for (final m in messages)
        if (!m.isRead && notifiesIn(m.labelIds, chosen) && !await _store.hasMessage(accountId, m.id)) m,
    ];
    if (!moveChangesId(account.provider) || unknown.isEmpty) return unknown;
    final moved = await _store.copies(accountId, [for (final m in unknown) m.messageId]);
    return [
      for (final m in unknown)
        if (!moved.contains(m.messageId)) m,
    ];
  }

  /// Shows the notification of a Conversazione posticipata that came back (#443), with its latest unread [message], if
  /// the posta in arrivo of the Account notifies.
  Future<void> notifyReturned(Account account, Message message) async {
    if (!notifiesIn(message.labelIds, await _settings.notificationLabels(account.id))) return;
    await notify(account, [message], idOf: (m) => returnedNotificationId(m.conversationId));
  }

  /// Shows a notification for each of [messages] (from [fresh]) but those of the Conversazione on screen, oldest
  /// first: the batch comes in no order (Gmail fills it as its fetches complete), and the newest goes on top. The
  /// Account's summary goes first, once: Android sheds the updates that follow a burst of posts.
  /// [idOf]: the id of its notification, the message's unless said.
  Future<void> notify(Account account, List<Message> messages, {String Function(Message m) idOf = _idOf}) async {
    final accountId = account.id;
    final notified = [
      for (final m in messages)
        if (!_open.isOpen((accountId: accountId, conversationId: m.conversationId))) m,
    ]..sort(_byDate);
    if (notified.isEmpty) return;
    final actions = buttonsOf(await _settings.notificationActions());
    final answered = await _safely(
      accountId,
      () => _notifications.summarize(accountId, account.address, [for (final m in notified) idOf(m)]),
    );
    // An OS that does not answer one call will not answer the next: the sync does not wait once per message.
    if (!answered) return;
    for (final m in notified) {
      final answered = await _safely(
        accountId,
        () => _notifications.show(
          MailNotification(
            conversation: (accountId: accountId, conversationId: m.conversationId),
            messageId: idOf(m),
            accountAddress: account.address,
            sender: switch (m.fromName) {
              final name? when name.isNotEmpty => name,
              _ => m.from,
            },
            subject: m.subject,
            preview: m.snippet,
            actions: [
              for (final a in actions)
                if (_offers(account, m, a)) a,
            ],
          ),
        ),
      );
      if (!answered) return;
    }
  }

  /// Archivia and Posticipa take a message out of the inbox: elsewhere they would do nothing (#413). Posticipa not on
  /// one whose momento would be lost (#443).
  static bool _offers(Account account, Message m, NotificationAction action) => switch (action) {
    NotificationAction.archive => m.labelIds.contains(inboxLabelId),
    NotificationAction.snooze => m.labelIds.contains(inboxLabelId) && m.keepsConversation(account.provider),
    _ => true,
  };

  static String _idOf(Message m) => m.id;

  /// A notification the OS refuses does not stop the next ones nor the sync; false when the OS did not answer at all.
  static Future<bool> _safely(String accountId, Future<void> Function() post) async {
    try {
      await post().timeout(notificationWithin);
    } on TimeoutException {
      debugPrint('[notifiche] $accountId: no answer from the OS');
      return false;
    } on Object catch (e) {
      // The type only: the error may quote the message.
      debugPrint('[notifiche] $accountId: show failed, ${e.runtimeType}');
    }
    return true;
  }

  /// By date; on the same date by Provider id, so the order never depends on the batch's.
  static int _byDate(Message a, Message b) => switch (a.date.compareTo(b.date)) {
    0 => a.id.compareTo(b.id),
    final c => c,
  };
}
