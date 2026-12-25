import 'package:drift/drift.dart';

import '../domain/mail_action.dart';
import '../domain/message.dart';
import '../domain/snoozed.dart';
import 'postino_database.dart';
import 'snoozed_json.dart';

/// The momenti di ritorno of the Conversazioni posticipate (#443): voci of the Impostazioni di Postino, so the first
/// device to run brings each back (ADR 0004). Which messages wait is their Etichetta Posticipati, never the voce.
class SnoozeStore(final PostinoDatabase _db) {
  /// The voce each «trattenuta» Azione replaced, by key, until its Annulla window ends.
  final _before = <String, ({String? value, DateTime until})>{};

  /// [action] was queued on [messageIds]: Posticipa sets the momento of their Conversazioni, any other placement
  /// clears it once nothing of the Conversazione waits any more. With [heldUntil], [cancelled] takes it back.
  Future<void> queued(
    String accountId,
    Iterable<String> messageIds,
    MailAction action, {
    required DateTime at,
    DateTime? heldUntil,
  }) async {
    if (action.attribute != placementAttribute) return;
    for (final conversationId in await _conversationsOf(accountId, messageIds)) {
      final key = snoozeKey(accountId, conversationId);
      final old = await _db.postinoSettingsDao.read(key);
      final waits = await _waits(accountId, conversationId);
      final String? value;
      if (action is Snooze) {
        // Nothing of it was in the posta in arrivo, or an Azione without its momento (a Conflitto resolved).
        if (!waits || action.until == null) continue;
        value = encodeSnoozed(Snoozed(until: action.until!));
      } else {
        if (waits) continue;
        value = null;
      }
      // Its older messages, reached later: the voce before the Azione stays the one to give back.
      if (old == value) continue;
      if (heldUntil == null) {
        _before.remove(key);
      } else {
        _before[key] = (value: old, until: heldUntil);
      }
      await _db.postinoSettingsDao.write(key, value, at: at);
    }
  }

  /// Annulla of [action] at [now]: the momenti it changed are as before it. False when there was none to give back.
  Future<bool> cancelled(
    String accountId,
    Iterable<String> messageIds,
    MailAction action, {
    required DateTime now,
  }) async {
    if (action.attribute != placementAttribute) return false;
    var any = false;
    for (final conversationId in await _conversationsOf(accountId, messageIds)) {
      final key = snoozeKey(accountId, conversationId);
      final before = _before.remove(key);
      if (before == null || !now.isBefore(before.until)) continue;
      await _db.postinoSettingsDao.write(key, before.value, at: now);
      any = true;
    }
    return any;
  }

  /// The momenti of the Account, by Conversazione.
  Future<Map<String, Snoozed>> of(String accountId) async {
    final prefix = snoozeKey(accountId, '');
    return {
      for (final r in await _db.postinoSettingsDao.readPrefixWithTombstones(prefix))
        if (!r.deleted) r.key.substring(prefix.length): ?decodeSnoozed(r.value),
    };
  }

  /// Sets the momento of the Conversazione; null clears it. A pending Annulla no longer gives back the one before.
  // ponytail: a tombstone per Conversazione ever posticipata stays in the file; prune the old ones if it grows big.
  Future<void> set(String accountId, String conversationId, Snoozed? snoozed, {required DateTime at}) {
    final key = snoozeKey(accountId, conversationId);
    _before.remove(key);
    return _db.postinoSettingsDao.write(key, snoozed == null ? null : encodeSnoozed(snoozed), at: at);
  }

  /// The return of [snoozed] is concluded: the Provider moved it, or refused to.
  Future<void> concluded(String accountId, String conversationId, Snoozed snoozed) => _afterReturn(
    accountId,
    conversationId,
    snoozed,
    Snoozed(until: snoozed.until, returnedAt: snoozed.returnedAt, moved: true),
  );

  /// Clears the momento [snoozed], back once and in Posticipati again.
  Future<void> dropReturned(String accountId, String conversationId, Snoozed snoozed) =>
      _afterReturn(accountId, conversationId, snoozed, null);

  /// [to] in place of [from], only while the voce is still that, and as of its return: a momento chosen since, here or
  /// on another device, wins.
  Future<void> _afterReturn(String accountId, String conversationId, Snoozed from, Snoozed? to) =>
      _db.transaction(() async {
        final stored = decodeSnoozed(await _db.postinoSettingsDao.read(snoozeKey(accountId, conversationId)));
        if (stored == from) await set(accountId, conversationId, to, at: from.returnedAt!);
      });

  /// Concludes the returns the Provider has: nothing of the Conversazione waits, nor is queued or in a Conflitto.
  Future<void> settle(String accountId) async {
    final waits = await waiting(accountId);
    for (final MapEntry(key: id, value: snoozed) in (await of(accountId)).entries) {
      if (snoozed.returnedAt == null || snoozed.moved || waits.containsKey(id)) continue;
      final messages = await _db
          .customSelect(
            'SELECT id FROM messages WHERE account_id = ?1 AND conversation_id = ?2',
            variables: [Variable(accountId), Variable(id)],
          )
          .get();
      if (messages.isEmpty) continue;
      var open = false;
      for (final m in messages) {
        open = open || await _db.intentsDao.touches(accountId, m.read<String>('id'));
      }
      if (open) continue;
      await concluded(accountId, id, snoozed);
    }
  }

  /// The Conversazioni of the Account with a message in Posticipati, with the Message-ID of those messages: their
  /// ids change as they move on IMAP.
  Future<Map<String, Set<String>>> waiting(String accountId) async {
    final out = <String, Set<String>>{};
    for (final r
        in await _db
            .customSelect(
              'SELECT m.conversation_id AS c, m.message_id AS h $_waitingFrom',
              variables: [Variable(accountId), const Variable(snoozedLabelId), const Variable(trashLabelId)],
            )
            .get()) {
      (out[r.read<String>('c')] ??= {}).add(r.read<String>('h'));
    }
    return out;
  }

  Future<bool> _waits(String accountId, String conversationId) async =>
      (await _db
              .customSelect(
                'SELECT 1 $_waitingFrom AND m.conversation_id = ?4 LIMIT 1',
                variables: [
                  Variable(accountId),
                  const Variable(snoozedLabelId),
                  const Variable(trashLabelId),
                  Variable(conversationId),
                ],
              )
              .get())
          .isNotEmpty;

  static const _waitingFrom =
      'FROM messages m JOIN message_labels l ON l.account_id = m.account_id AND l.message_id = m.id '
      'WHERE m.account_id = ?1 AND l.label_id = ?2 AND NOT EXISTS (SELECT 1 FROM message_labels x '
      'WHERE x.account_id = m.account_id AND x.message_id = m.id AND x.label_id = ?3)';

  Future<Set<String>> _conversationsOf(String accountId, Iterable<String> messageIds) async => {
    for (final id in messageIds) ?await _db.messagesDao.conversationOf(accountId, id),
  };
}
