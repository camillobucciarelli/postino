import 'package:injectable/injectable.dart';

import 'accounts_repository.dart';
import 'copy_access_code_use_case.dart';
import 'inbox_repository.dart';
import 'mail_action.dart';
import 'mail_notification.dart';
import 'mail_sync.dart';
import 'message.dart';
import 'message_access_code.dart';
import 'notification_action.dart';
import 'notification_labels.dart';
import 'notifications.dart';
import 'platform_services.dart';
import 'result.dart';
import 'settings_repository.dart';
import 'snooze_times.dart';
import 'snooze_times_repository.dart';
import 'still_snoozed.dart';

/// The Posticipa of a notification and the messages it was applied to.
typedef SnoozeTaken = ({Snooze snooze, List<String> ids});

/// A button of a notification (#211): its Azione on the unread messages of the Conversazione in the Etichette that
/// notify (#413; what the notification is about: the read ones and those elsewhere stay as they are), through the
/// offline queue (applied here at once, the replay tried now when the Account is attivo, ADR 0008); then the
/// notifications of the Conversazione's messages go (#238), also when the Azione leaves something unread (Stella).
/// Posticipa takes the whole Conversazione, to «Domani» (#443); «Copia codice» only the message of the notification
/// (#466), deleted once its code is copied if the Impostazioni say so. No Annulla: the notification is gone. The same from
/// the main isolate and from the background one (iOS, Android).
@injectable
class NotificationActionUseCase(
  final MailSync _sync,
  final InboxRepository _inbox,
  final AccountsRepository _accounts,
  final Notifications _notifications,
  final SettingsRepository _settings,
  final SnoozeTimesRepository _snoozeTimes,
  final Clock _clock,
  final CopyAccessCodeUseCase _copyCode,
) {
  /// Lega la coda delle Azioni alle notifiche.
  this;

  /// Runs [tap]; completes once the Azione is applied here and its replay ended (or could not start). Without
  /// [replay] (a background engine, before it owns the sync) it is only queued and applied here, and the Posticipa
  /// answered, with the messages it took, is for [snoozeOlder] once it owns it; null otherwise.
  Future<SnoozeTaken?> run(NotificationActionTap tap, {bool replay = true}) async {
    final NotificationActionTap(:conversation, :action, :messageId) = tap;
    final messages = await _messages(conversation);
    if (action == NotificationAction.copyCode) {
      await _copy(conversation, messages.where((m) => m.id == messageId).firstOrNull, replay: replay);
      return null;
    }
    final chosen = await _settings.notificationLabels(conversation.accountId);
    // Posticipa takes the whole Conversazione: with its read messages still there it would not leave.
    final whole = action == NotificationAction.snooze;
    if (whole) {
      final accounts = await _accounts.watchAccounts().first;
      final provider = accounts.where((a) => a.id == conversation.accountId).firstOrNull?.provider;
      // It could not come back: its notification does not offer it, unless such a message came after.
      if (!messages.every((m) => m.keepsConversation(provider))) return null;
    }
    final ids = [
      for (final m in messages)
        if (whole || !m.isRead && notifiesIn(m.labelIds, chosen)) m.id,
    ];
    final mailAction = whole
        ? Snooze(snoozeTomorrow(_clock.now().toLocal(), await _snoozeTimes.watch().first))
        : action.mailAction;
    await _sync.act(conversation.accountId, ids, mailAction, replay: replay);
    // Every message's of the Conversazione (#238): the Azione was on all of them.
    await _dismiss(conversation.accountId, messages);
    if (mailAction is! Snooze) return null;
    final taken = (snooze: mailAction, ids: ids);
    if (!replay) return taken;
    await snoozeOlder(conversation, taken);
    return null;
  }

  /// The code of [message] to the clipboard, then the message to the Cestino. Nothing when it is gone meanwhile; when
  /// the copy fails the message stays, with its code.
  Future<void> _copy(ConversationKey conversation, Message? message, {required bool replay}) async {
    if (message == null) return;
    final accounts = await _accounts.watchAccounts().first;
    final self = accounts.where((a) => a.id == conversation.accountId).firstOrNull?.address;
    final code = self == null ? null : accessCodeOf(message, self: self);
    if (code == null) return;
    final copied = await _copyCode.copy(code);
    if (copied == CodeCopied.failed) return;
    if (copied == CodeCopied.deleteMessage) {
      await _sync.act(conversation.accountId, [message.id], NotificationAction.copyCode.mailAction, replay: replay);
    }
    await _dismiss(conversation.accountId, [message]);
  }

  Future<void> _dismiss(String accountId, List<Message> messages) async {
    try {
      await _notifications.cancel(accountId, [for (final m in messages) m.id]);
    } on Object catch (_) {
      // The Azione is done: a notification the OS keeps (or already took away) changes nothing.
    }
  }

  /// After the Posticipa [taken] on the messages here, on the older ones the sync window left out too, as from the list: left in
  /// the posta in arrivo they would keep the Conversazione there. Not when it no longer waits for that momento
  /// ([stillSnoozed]). Only the owner of the sync calls it: it sends the Azioni, and them alone.
  // ponytail: offline, or while a background task owns the sync, they stay in the posta in arrivo; retry if that is seen.
  Future<void> snoozeOlder(ConversationKey conversation, SnoozeTaken taken) async {
    final (:accountId, :conversationId) = conversation;
    final (:snooze, :ids) = taken;
    if (await _sync.completeConversation(accountId, conversationId) is! Ok) return;
    if (!await stillSnoozed(_inbox, accountId, conversationId, snooze)) return;
    final older = [
      for (final m in await _messages(conversation))
        if (!ids.contains(m.id) && m.labelIds.contains(inboxLabelId)) m.id,
    ];
    if (older.isEmpty) return;
    await _sync.act(accountId, older, snooze, replay: false);
    await _sync.replayActions(accountId);
  }

  Future<List<Message>> _messages(ConversationKey conversation) async => [
    for (final m in await _inbox.watchConversation(conversation.accountId, conversation.conversationId).first)
      m.message,
  ];
}
