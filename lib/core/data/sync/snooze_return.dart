import '../../domain/account.dart';
import '../../domain/mail_action.dart';
import '../../domain/message.dart';
import '../../domain/platform_services.dart';
import '../../domain/settings_sync_control.dart';
import '../../domain/snoozed.dart';
import '../mail_store.dart';
import 'new_mail_notifier.dart';

/// Brings the Conversazioni posticipate back (#443), inside the Account's queue: at their momento di ritorno, or as
/// soon as a reply comes. The Provider only holds them in Posticipati (ADR 0004): the first device to run moves them,
/// the others see the move at their sync.
class SnoozeReturn(
  final MailStore _store,
  final NewMailNotifier _newMail,
  final Clock _clock,

  /// The momenti chosen on the other devices come with the Impostazioni di Postino.
  final SettingsSyncControl _settings,
) {
  /// How long the voce of one that came back, or that nothing here waits for, is kept: its row keeps its sign and its
  /// place, and another device's momento may come before the messages it moved.
  static const keptFor = Duration(days: 7);

  /// The Account's queue waits this long at most for the Impostazioni.
  static const settingsWithin = Duration(seconds: 5);

  /// What waits before a batch is applied, for [afterSync].
  Future<Map<String, Set<String>>> waiting(String accountId) => _store.snoozes.waiting(accountId);

  /// After a batch with the new messages [arrived]: what is due comes back, and what a reply came for. A Conversazione
  /// of [before] no longer waiting was moved elsewhere: by the device that brought it back, which this one notifies
  /// too, or by the user, whose momento then goes. True when there is something to replay.
  Future<bool> afterSync(Account account, Map<String, Set<String>> before, List<Message> arrived) async {
    final accountId = account.id;
    final now = _clock.now();
    final waits = await waiting(accountId);
    final momenti = await _momenti(accountId, now, {...waits.keys, ...before.keys}, online: true);
    for (final MapEntry(key: conversationId, value: headers) in before.entries) {
      final snoozed = momenti[conversationId];
      if (snoozed == null || waits.containsKey(conversationId)) continue;
      // No longer stored here says nothing of where it is: only a message seen elsewhere was moved.
      if (!(await _messages(accountId, conversationId)).any((m) => headers.contains(m.messageId))) continue;
      if (snoozed.returnedAt != null) {
        await _notify(account, conversationId);
      } else if (!snoozed.isDue(now)) {
        await _store.snoozes.set(accountId, conversationId, null, at: now);
      }
      // Due, and not said to be back: the device that moved it may still have to say so.
    }
    final answered = {
      for (final m in arrived)
        if (m.labelIds.contains(inboxLabelId) && waits.containsKey(m.conversationId)) m.conversationId,
    };
    for (final conversationId in answered) {
      await _restore(accountId, conversationId);
      // The reply is what is new, and it notifies itself.
      await _store.snoozes.set(accountId, conversationId, null, at: now);
    }
    return await due(account, online: true, momenti: momenti) || answered.isNotEmpty;
  }

  /// Brings back what is due now, offline too: the Provider hears of it at the replay, which drops it if it came back
  /// elsewhere first ([MailStore.returnedElsewhere]). True when something was.
  Future<bool> due(Account account, {required bool online, Map<String, Snoozed>? momenti}) async {
    final accountId = account.id;
    final now = _clock.now();
    final waits = await waiting(accountId);
    var any = false;
    for (final MapEntry(key: conversationId, value: snoozed)
        in (momenti ?? await _momenti(accountId, now, waits.keys.toSet(), online: online)).entries) {
      if (waits.containsKey(conversationId)) {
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

  /// Tells the other devices what came back, now: a background task ends before the next cycle of the Impostazioni.
  Future<void> share() => _settings.syncNow().timeout(settingsWithin, onTimeout: () {});

  /// The momenti of the Account. When one of [conversationIds] is due, those of the other devices first: it may have
  /// come back there already, or have another momento.
  Future<Map<String, Snoozed>> _momenti(
    String accountId,
    DateTime now,
    Set<String> conversationIds, {
    required bool online,
  }) async {
    final here = await _store.snoozes.of(accountId);
    if (!online || !conversationIds.any((id) => here[id]?.isDue(now) ?? false)) return here;
    await share();
    return _store.snoozes.of(accountId);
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
