import '../../domain/account.dart';
import '../../domain/mail_action.dart';
import '../../domain/message.dart';
import '../../domain/platform_services.dart';
import '../../domain/snoozed.dart';
import '../mail_store.dart';
import 'new_mail_notifier.dart';

/// Brings the Conversazioni posticipate back (#443), inside the Account's queue: at their momento di ritorno, or as
/// soon as a reply comes. The Provider only holds them in Posticipati (ADR 0004): the first device to run moves them,
/// the others see the move at their sync.
class SnoozeReturn(final MailStore _store, final NewMailNotifier _newMail, final Clock _clock) {
  /// How long the voce of one that came back, or that nothing here waits for, is kept: its row keeps its sign and its
  /// place, and another device's momento may come before the messages it moved.
  static const keptFor = Duration(days: 7);

  /// What waits before a batch is applied, for [afterSync].
  Future<Set<String>> waiting(String accountId) => _store.snoozes.waiting(accountId);

  /// After a batch with the new messages [arrived]: what is due comes back, and what a reply came for. A Conversazione
  /// of [before] no longer waiting was moved elsewhere: by the device that brought it back, which this one notifies
  /// too, or by the user, whose momento then goes. True when there is something to replay.
  Future<bool> afterSync(Account account, Set<String> before, List<Message> arrived) async {
    final accountId = account.id;
    final momenti = await _store.snoozes.of(accountId);
    final now = _clock.now();
    final waits = await waiting(accountId);
    for (final conversationId in before.difference(waits)) {
      final snoozed = momenti[conversationId];
      if (snoozed == null) continue;
      if (snoozed.returnedAt != null || snoozed.isDue(now)) {
        await _notify(account, conversationId);
      } else {
        await _store.snoozes.set(accountId, conversationId, null, at: now);
      }
    }
    final answered = {
      for (final m in arrived)
        if (m.labelIds.contains(inboxLabelId) && waits.contains(m.conversationId)) m.conversationId,
    };
    for (final conversationId in answered) {
      await _restore(accountId, conversationId);
      // The reply is what is new, and it notifies itself.
      await _store.snoozes.set(accountId, conversationId, null, at: now);
    }
    return await due(account) || answered.isNotEmpty;
  }

  /// Brings back what is due now, offline too: the Provider hears of it at the replay. True when something was.
  Future<bool> due(Account account) async {
    final accountId = account.id;
    final now = _clock.now();
    final momenti = await _store.snoozes.of(accountId);
    if (momenti.isEmpty) return false;
    final waits = await waiting(accountId);
    var any = false;
    for (final MapEntry(key: conversationId, value: snoozed) in momenti.entries) {
      if (waits.contains(conversationId)) {
        if (!snoozed.isDue(now)) continue;
        final newest = (await _restore(accountId, conversationId)).last;
        await _store.queue(accountId, [newest], const MarkUnread());
        await _store.snoozes.set(
          accountId,
          conversationId,
          Snoozed(until: snoozed.until, returnedAt: now),
          at: now,
        );
        await _notify(account, conversationId);
        any = true;
      } else if (now.difference(snoozed.returnedAt ?? snoozed.until) > keptFor) {
        await _store.snoozes.set(accountId, conversationId, null, at: now);
      }
    }
    return any;
  }

  /// The messages in Posticipati back to the posta in arrivo, queued; their ids, the oldest first.
  Future<List<String>> _restore(String accountId, String conversationId) async {
    final ids = [
      for (final m in await _messages(accountId, conversationId))
        if (m.labelIds.contains(snoozedLabelId) && !m.labelIds.contains(trashLabelId)) m.id,
    ];
    await _store.queue(accountId, ids, const Restore());
    return ids;
  }

  Future<void> _notify(Account account, String conversationId) async {
    final unread = [
      for (final m in await _messages(account.id, conversationId))
        if (!m.isRead && m.labelIds.contains(inboxLabelId) && !m.labelIds.contains(trashLabelId)) m,
    ];
    if (unread.isNotEmpty) await _newMail.notifyReturned(account, unread.last);
  }

  Future<List<Message>> _messages(String accountId, String conversationId) async => [
    for (final m in await _store.watchConversation(accountId, conversationId).first) m.message,
  ];
}
