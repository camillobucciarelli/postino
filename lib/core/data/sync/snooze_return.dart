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

  /// A return said by another device and still not on the Provider after this: that device stopped midway, and any
  /// other finishes it.
  static const finishAfter = Duration(minutes: 10);

  /// The Account's queue waits this long at most for the Impostazioni.
  static const settingsWithin = Duration(seconds: 5);

  /// What waits before a batch is applied, for [afterSync].
  Future<Map<String, Set<String>>> waiting(String accountId) => _store.snoozes.waiting(accountId);

  /// After a batch with the new messages [arrived]: what is due comes back, and what a reply came for. A Conversazione
  /// of [before] no longer waiting was moved elsewhere: by the device that brought it back, which this one notifies
  /// too, or by the user, whose momento then goes. Not [complete], the batch left messages for later: one stored here may
  /// not be where the Provider has it, so nothing is said of the returns. True when there is something to replay.
  Future<bool> afterSync(
    Account account,
    Map<String, Set<String>> before,
    List<Message> arrived, {
    required bool complete,
  }) async {
    final accountId = account.id;
    final now = _clock.now();
    final waits = await waiting(accountId);
    final momenti = await _store.snoozes.of(accountId);
    for (final MapEntry(key: conversationId, value: headers) in before.entries) {
      final snoozed = momenti[conversationId];
      if (snoozed == null || waits.containsKey(conversationId)) continue;
      if (_stillWaiting(waits, headers) case final elsewhere?) {
        await _store.snoozes.moved(accountId, conversationId, elsewhere, snoozed, at: now);
        continue;
      }
      // No longer stored here says nothing of where it is: only a message seen elsewhere was moved.
      if (!(await _messages(accountId, conversationId)).any((m) => headers.contains(m.messageId))) continue;
      if (snoozed.returnedAt != null) {
        await _notify(account, conversationId);
      } else if (!snoozed.isDue(now)) {
        await _store.snoozes.set(accountId, conversationId, null, at: now);
      }
      // Due, and not said to be back: the device that moved it may still have to say so.
    }
    // Back once, the return concluded, and in Posticipati again: the user put it there elsewhere (or the Provider refused
    // the return), so no momento and it stays. As of the return, so a momento chosen since wins. Not at once: this batch
    // may be older than the move.
    if (complete) {
      for (final id in waits.keys) {
        if (momenti[id] case final Snoozed s && Snoozed(moved: true, :final returnedAt?)
            when now.difference(returnedAt) > finishAfter) {
          await _store.snoozes.dropReturned(accountId, id, s);
        }
      }
    }
    final answered = await _answered(accountId, arrived);
    final returned = await due(account) || answered;
    if (complete) await _store.snoozes.settle(accountId);
    return returned;
  }

  /// The Conversazione where a message of [headers] still waits: its own was not known when it arrived (#427).
  static String? _stillWaiting(Map<String, Set<String>> waits, Set<String> headers) {
    for (final MapEntry(key: id, value: waiting) in waits.entries) {
      if (waiting.any((h) => h.isNotEmpty && headers.contains(h))) return id;
    }
    return null;
  }

  /// Whether one that waits with [snoozed] is to bring back now.
  static bool _toBring(Snoozed snoozed, DateTime now) => switch (snoozed.returnedAt) {
    null => snoozed.isDue(now),
    final at => !snoozed.moved && now.difference(at) > finishAfter,
  };

  /// Of a whole [snapshot], just applied, what may be a reply to a Conversazione that waits: nothing in it reads as new,
  /// so what is in the posta in arrivo, newer than every message that waits.
  Future<List<Message>> replies(String accountId, List<Message> snapshot) async {
    final waits = await waiting(accountId);
    final newest = <String, DateTime>{};
    for (final m in snapshot) {
      if (!(waits[m.conversationId]?.contains(m.messageId) ?? false)) continue;
      final date = newest[m.conversationId];
      if (date == null || m.date.isAfter(date)) newest[m.conversationId] = m.date;
    }
    return [
      for (final m in snapshot)
        if (m.labelIds.contains(inboxLabelId))
          if (newest[m.conversationId] case final date? when m.date.isAfter(date)) m,
    ];
  }

  /// [messages] of one Conversazione, just downloaded to open it, [unknown] those not stored before: a reply among them
  /// brings it back now, as the next batch will not say it is new. An older one is only outside the sync window.
  /// True when there is something to replay.
  Future<bool> downloaded(String accountId, List<Message> messages, {required List<Message> unknown}) async {
    final ids = {for (final m in unknown) m.id};
    return _answered(accountId, [
      for (final m in await replies(accountId, messages))
        if (ids.contains(m.id)) m,
    ]);
  }

  /// Brings back at once the Conversazioni that wait and have a message of [arrived] in the posta in arrivo; their
  /// momento goes. True when there was one. A new copy of a message that waits is no reply: another device brought it
  /// back, and its going from Posticipati is not known yet (#427).
  Future<bool> _answered(String accountId, List<Message> arrived) async {
    final waits = await waiting(accountId);
    final answered = {
      for (final m in arrived)
        if (m.labelIds.contains(inboxLabelId))
          if (waits[m.conversationId] case final headers? when m.messageId.isEmpty || !headers.contains(m.messageId))
            m.conversationId,
    };
    for (final conversationId in answered) {
      await _restore(accountId, conversationId);
      // The reply is what is new, and it notifies itself.
      await _store.snoozes.set(accountId, conversationId, null, at: _clock.now());
    }
    return answered.isNotEmpty;
  }

  /// Brings back what is due now, offline too: the Provider hears of it at the replay, which drops it if it came back
  /// elsewhere first ([MailStore.returnedElsewhere]). True when something was.
  /// [offline]: its replay waits for the network, and another device's momento may come first.
  Future<bool> due(Account account, {bool offline = false}) async {
    final accountId = account.id;
    final now = _clock.now();
    final waits = await waiting(accountId);
    // Back here, not on the Provider yet: its voce says so until it is, however long this device stays offline.
    final pending = await _store.snoozes.pendingReturns(accountId);
    var any = false;
    for (final MapEntry(key: conversationId, value: snoozed) in (await _store.snoozes.of(accountId)).entries) {
      if (waits.containsKey(conversationId)) {
        if (!_toBring(snoozed, now)) continue;
        final newest = (await _restore(accountId, conversationId)).last;
        await _store.queue(accountId, [newest], const MarkUnread());
        final back = Snoozed(until: snoozed.until, returnedAt: now);
        await _store.snoozes.returned(accountId, conversationId, back, offline: offline);
        await _notify(account, conversationId);
        any = true;
      } else if (now.difference(snoozed.returnedAt ?? snoozed.until) > keptFor && !pending.contains(conversationId)) {
        await _store.snoozes.set(accountId, conversationId, null, at: now);
      }
    }
    return any;
  }

  /// Tells the other devices what came back, now: a background task ends before the next cycle of the Impostazioni.
  Future<void> share() => _settings.syncNow().timeout(settingsWithin, onTimeout: () {});

  /// After the replay of what came back: the others learn at once that it is concluded, refused too. [complete] as in
  /// [afterSync].
  Future<void> settled(String accountId, {required bool complete}) async {
    if (complete) await _store.snoozes.settle(accountId);
    await share();
  }

  /// Before a batch: when something that waits is due, the momenti of the other devices first. It may have come back
  /// there already, or have another momento.
  Future<void> refresh(String accountId) async {
    final now = _clock.now();
    final momenti = await _store.snoozes.of(accountId);
    if (!momenti.values.any((s) => _toBring(s, now))) return;
    final waits = await waiting(accountId);
    if (momenti.entries.any((e) => waits.containsKey(e.key) && _toBring(e.value, now))) await share();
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
