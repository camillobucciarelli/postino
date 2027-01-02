import 'package:drift/drift.dart';

import '../domain/mail_action.dart';
import '../domain/mail_provider.dart' show SyncBatch;
import '../domain/message.dart';
import 'action_codec.dart';
import 'postino_database.dart';

/// What the Cestino of an Account holds here, for Svuota Cestino (#378).
class TrashStore(final PostinoDatabase _db) {
  /// The messages in the Cestino here, their Message-ID by id.
  Future<Map<String, String>> messages(String accountId) async => {
    for (final r
        in await _db
            .customSelect(
              'SELECT m.id, m.message_id FROM messages m JOIN message_labels l ON l.account_id = m.account_id '
              'AND l.message_id = m.id WHERE m.account_id = ?1 AND l.label_id = ?2',
              variables: [Variable(accountId), const Variable(trashLabelId)],
            )
            .get())
      r.read<String>('id'): r.read<String>('message_id'),
  };

  /// The messages in the Cestino here whose Elimina (also definitiva, also within its Annulla) is still to send, those
  /// in a Conflitto apart.
  Future<Set<String>> unsent(String accountId) async {
    final here = await messages(accountId);
    final open = {for (final c in await _conflicts(accountId)) c.messageId};
    const inTrash = {Placement.trash, Placement.deleted};
    return {
      for (final v in await _voci(accountId))
        if (v.attribute == placementAttribute &&
            inTrash.contains(decodeValue(v.attribute, v.wanted)) &&
            here.containsKey(v.messageId) &&
            !open.contains(v.messageId))
          v.messageId,
    };
  }

  /// The messages the user has already eliminato definitivamente, still to send.
  Future<Set<String>> askedForGood(String accountId) async => {
    for (final v in await _voci(accountId))
      if (v.attribute == placementAttribute && decodeValue(v.attribute, v.wanted) == Placement.deleted) v.messageId,
  };

  /// Of [ids], those an Elimina definitivamente still waits for go back to an ordinary Elimina.
  Future<void> takeBack(String accountId, Set<String> ids) => _db.intentsDao.takeBackForGood(accountId, ids);

  /// Of [ids], those still in the Cestino here or with a voce that moves them still to send.
  Future<Set<String>> left(String accountId, Set<String> ids) async => {
    ...ids.intersection((await messages(accountId)).keys.toSet()),
    for (final v in await _voci(accountId))
      if (v.attribute == placementAttribute && ids.contains(v.messageId)) v.messageId,
  };

  /// The messages the Provider's Cestino says nothing sure about: where they are or their Etichette wait to be sent, or
  /// are in a Conflitto. By id and by Message-ID: a voce may be queued under an older id (IMAP).
  Future<({Set<String> ids, Set<String> messageIds})> waiting(String accountId) async {
    final ids = <String>{};
    final messageIds = <String>{};
    for (final v in await _voci(accountId)) {
      if (v.attribute != placementAttribute && labelIdOf(v.attribute) == null) continue;
      ids.add(v.messageId);
      if (v.rfcMessageId case final id?) messageIds.add(id);
    }
    for (final c in await _conflicts(accountId)) {
      ids.add(c.messageId);
      if (await _db.messagesDao.rfcMessageId(accountId, c.messageId) case final id?) messageIds.add(id);
    }
    return (ids: ids, messageIds: messageIds..remove(''));
  }

  /// Forgets [ids], deleted for good on the Provider: messages, bodies, search index and every voce. [older]: ids the
  /// same messages may still have here, forgotten only while in the Cestino with nothing to send. The cursor stays.
  Future<void> forget(String accountId, Set<String> ids, {Set<String> older = const {}}) => _db.transaction(() async {
    final here = older.isEmpty ? const <String>{} : (await messages(accountId)).keys.toSet();
    final busy = older.isEmpty ? const <String>{} : (await waiting(accountId)).ids;
    final gone = [...ids, ...older.intersection(here).difference(busy).difference(ids)];
    for (final id in gone) {
      await (_db.delete(_db.intents)..where((t) => t.accountId.equals(accountId) & t.messageId.equals(id))).go();
    }
    await _db.messagesDao.applySync(accountId, SyncBatch(cursor: '', removedMessageIds: gone), saveCursor: false);
  });

  Future<List<IntentRow>> _voci(String accountId) =>
      (_db.select(_db.intents)..where((t) => t.accountId.equals(accountId))).get();

  Future<List<ConflictRow>> _conflicts(String accountId) =>
      (_db.select(_db.conflicts)..where((t) => t.accountId.equals(accountId))).get();
}
