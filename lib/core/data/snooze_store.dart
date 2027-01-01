import 'dart:convert';

import 'package:drift/drift.dart';

import '../domain/mail_action.dart';
import '../domain/message.dart';
import '../domain/snoozed.dart';
import 'action_codec.dart';
import 'daos/messages_dao_notifications.dart';
import 'postino_database.dart';
import 'snoozed_json.dart';

/// The momenti di ritorno of the Conversazioni posticipate (#443): voci of the Impostazioni di Postino, so the first
/// device to run brings each back (ADR 0004). Which messages wait is their Etichetta Posticipati, never the voce.
class SnoozeStore(final PostinoDatabase _db) {
  /// The voce each «trattenuta» Azione replaced, by key, until its Annulla window ends, and whether it was a return still
  /// to send.
  final _before = <String, ({String? value, bool pending, DateTime until})>{};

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
      // An Azione of the user: where it goes now is not our return any more.
      final pending = await _dropPending(accountId, conversationId);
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
      if (old == value) {
        // Nothing takes back Elimina definitivamente (#378), nor the Azione before it: its Annulla has no voce to give
        // back.
        if (action is DeletePermanently) _before.remove(key);
        continue;
      }
      if (heldUntil == null) {
        _before.remove(key);
      } else {
        _before[key] = (value: old, pending: pending, until: heldUntil);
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
      if (before.pending) await _keepPending(accountId, {...await _pending(accountId), conversationId});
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

  /// What waits in the Conversazione [from] with [snoozed] is now known to be of [to]: its momento goes there, unless [to]
  /// has its own still to come.
  Future<void> moved(String accountId, String from, String to, Snoozed snoozed, {required DateTime at}) =>
      _db.transaction(() async {
        final own = (await of(accountId))[to];
        if (own == null || own.returnedAt != null) await set(accountId, to, snoozed, at: at);
        await set(accountId, from, null, at: at);
      });

  /// [snoozed] came back here, its move to the Provider queued. [offline], it is stamped just after the momento it
  /// replaces, not now: another one chosen elsewhere meanwhile wins (ADR 0016), and [takeBackReturn] undoes the return.
  Future<void> returned(String accountId, String conversationId, Snoozed snoozed, {required bool offline}) =>
      _db.transaction(() async {
        final at = offline ? DateTime.fromMillisecondsSinceEpoch(0) : snoozed.returnedAt!;
        await set(accountId, conversationId, snoozed, at: at);
        await _keepPending(accountId, {...await _pending(accountId), conversationId});
      });

  /// The Conversazioni that came back whose return is still queued; the others are forgotten.
  Future<Set<String>> pendingReturns(String accountId) => _db.transaction(() async {
    final kept = await _pending(accountId);
    if (kept.isEmpty) return kept;
    final queued = {
      for (final id in kept)
        if ((await _queuedReturns(accountId, id)).isNotEmpty) id,
    };
    if (queued.length < kept.length) await _keepPending(accountId, queued);
    return queued;
  });

  /// Undoes the return still queued of the Conversazione: its messages are where they were, read as they were. What the
  /// user did since stays.
  Future<void> takeBackReturn(String accountId, String conversationId) => _db.transaction(() async {
    const unread = MarkUnread();
    for (final id in await _queuedReturns(accountId, conversationId)) {
      await _db.intentsDao.rejected(accountId, id, placementAttribute, encodeValue(Placement.inbox));
      await _db.intentsDao.rejected(accountId, id, unread.attribute, encodeValue(unread.wanted));
    }
    await _dropPending(accountId, conversationId);
  });

  /// The messages of the Conversazione with their move to the posta in arrivo in the queue.
  Future<List<String>> _queuedReturns(String accountId, String conversationId) async => [
    for (final id in await _db.messagesDao.messagesOf(accountId, conversationId))
      if ((await _db.intentsDao.voce(accountId, id, placementAttribute))?.wanted == encodeValue(Placement.inbox)) id,
  ];

  /// Only of this device, so not a voce: kept across a restart.
  static String _pendingKey(String accountId) => 'snooze_pending_returns.$accountId';

  Future<Set<String>> _pending(String accountId) async =>
      switch (await _db.deviceSettingsDao.read(_pendingKey(accountId))) {
        final json? => (jsonDecode(json) as List<Object?>).cast<String>().toSet(),
        null => {},
      };

  /// False when it was not pending.
  Future<bool> _dropPending(String accountId, String conversationId) async {
    final ids = await _pending(accountId);
    if (!ids.remove(conversationId)) return false;
    await _keepPending(accountId, ids);
    return true;
  }

  Future<void> _keepPending(String accountId, Set<String> ids) =>
      _db.deviceSettingsDao.write(_pendingKey(accountId), ids.isEmpty ? null : jsonEncode(ids.toList()));

  /// The Account is removed (#174): nothing of it is kept.
  Future<void> forgetPendingReturns(String accountId) => _keepPending(accountId, const {});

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
