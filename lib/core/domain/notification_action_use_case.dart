import 'package:injectable/injectable.dart';

import 'accounts_repository.dart';
import 'inbox_repository.dart';
import 'mail_action.dart';
import 'mail_sync.dart';
import 'notification_action.dart';
import 'notification_labels.dart';
import 'notifications.dart';
import 'platform_services.dart';
import 'settings_repository.dart';
import 'snooze_times.dart';
import 'snooze_times_repository.dart';

/// A button of a notification (#211): its Azione on the unread messages of the Conversazione in the Etichette that
/// notify (#413; what the notification is about: the read ones and those elsewhere stay as they are), through the
/// offline queue (applied here at once, the replay tried now when the Account is attivo, ADR 0008); then the
/// notifications of the Conversazione's messages go (#238), also when the Azione leaves something unread (Stella).
/// Posticipa takes the whole Conversazione, to «Domani» (#443). No Annulla: the notification is gone. The same from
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
) {
  /// Lega la coda delle Azioni alle notifiche.
  this;

  /// Runs [tap]; completes once the Azione is applied here and its replay ended (or could not start). Without
  /// [replay] (a background engine, before it owns the sync) it is only queued and applied here.
  Future<void> run(NotificationActionTap tap, {bool replay = true}) async {
    final (:conversation, :action) = tap;
    final messages = [
      for (final (:message, body: _)
          in await _inbox.watchConversation(conversation.accountId, conversation.conversationId).first)
        message,
    ];
    final chosen = await _settings.notificationLabels(conversation.accountId);
    // Posticipa takes the whole Conversazione: with its read messages still there it would not leave.
    final whole = action == NotificationAction.snooze;
    if (whole) {
      final accounts = await _accounts.watchAccounts().first;
      final provider = accounts.where((a) => a.id == conversation.accountId).firstOrNull?.provider;
      // It could not come back. The notification does not offer it, unless another message of the Conversazione did.
      if (!messages.every((m) => m.keepsConversation(provider))) return;
    }
    final ids = [
      for (final m in messages)
        if (whole || !m.isRead && notifiesIn(m.labelIds, chosen)) m.id,
    ];
    final mailAction = whole
        ? Snooze(snoozeTomorrow(_clock.now().toLocal(), await _snoozeTimes.watch().first))
        : action.mailAction;
    await _sync.act(conversation.accountId, ids, mailAction, replay: replay);
    try {
      // Every message's of the Conversazione (#238): the Azione was on all of them.
      await _notifications.cancel(conversation.accountId, [for (final m in messages) m.id]);
    } on Object catch (_) {
      // The Azione is done: a notification the OS keeps (or already took away) changes nothing.
    }
  }
}
