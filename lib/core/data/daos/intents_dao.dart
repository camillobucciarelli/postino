import 'package:drift/drift.dart';

import '../../domain/mail_action.dart';
import '../../domain/mail_provider.dart' show SyncBatch;
import '../../domain/message.dart';
import '../action_codec.dart';
import '../auto_labels_json.dart';
import '../postino_database.dart';
import '../tables/conflicts_table.dart';
import '../tables/intents_table.dart';
import '../tables/messages_table.dart';

part 'intents_dao.g.dart';

/// The offline queue of the Azioni (ADR 0008): applied here at once, then replayed on the Provider.
@DriftAccessor(tables: [Intents, Conflicts, Messages])
class IntentsDao(super.attachedDatabase) extends DatabaseAccessor<PostinoDatabase> with _$IntentsDaoMixin {
  /// The Account's voci to replay at [now]: a «trattenuta» one waits for its deadline, which then lapses.
  Future<List<IntentRow>> pending(String accountId, {required int now}) => transaction(() async {
    await (update(intents)..where(
          (t) => t.accountId.equals(accountId) & t.heldUntil.isNotNull() & t.heldUntil.isSmallerOrEqualValue(now),
        ))
        .write(const IntentsCompanion(heldUntil: Value(null), previous: Value(null)));
    return (select(intents)..where((t) => t.accountId.equals(accountId) & t.heldUntil.isNull())).get();
  });

  /// The voce of the message on [attribute], if queued.
  Future<IntentRow?> voce(String accountId, String messageId, String attribute) =>
      (select(intents)..where(_key(accountId, messageId, attribute))).getSingleOrNull();

  /// The Message-ID (RFC 5322) of the message with Provider id [messageId], as a voce kept it when queued; null if none did.
  Future<String?> rfcMessageId(String accountId, String messageId) async =>
      (await (select(intents)
                ..where(
                  (t) => t.accountId.equals(accountId) & t.messageId.equals(messageId) & t.rfcMessageId.isNotNull(),
                )
                ..limit(1))
              .getSingleOrNull())
          ?.rfcMessageId;

  /// Applies [action] to [messageIds] here at once and queues it, merging with the voce already on the same
  /// attribute: the last wanted value stays, with the first expected one. One transaction, so the messages of a
  /// Conversazione change all or none. [heldUntil] (ms since epoch) makes the voci «trattenute» until then.
  /// An Azione that changes nothing here queues nothing; one on an attribute in Conflitto expects the Provider's
  /// value, and the Conflitto closes once it reaches the Provider (its Annulla brings the Conflitto back as it was).
  Future<void> queue(String accountId, Iterable<String> messageIds, MailAction action, {int? heldUntil}) =>
      transaction(() async {
        final attribute = action.attribute;
        final wanted = encodeValue(action.wanted);
        final attributes = attachedDatabase.attributesDao;
        for (final messageId in messageIds) {
          final local = await attributes.read(accountId, messageId, attribute);
          // Gone from here (a sync removed it): nothing to change, nothing to replay.
          if (local == null) continue;
          // Posticipa takes only what is in the posta in arrivo (#443).
          if (action is Snooze && local != Placement.inbox.name) continue;
          // Ripristina reaches only the messages in the Cestino or in Posticipati: the Cestino shows its whole
          // Conversazione, and a reply in Inviati or an archived message must stay where it is (#372), unless it asks for them too.
          if (action is Restore && !action.archivedToo && local == Placement.archive.name) continue;
          // Elimina definitivamente reaches only the messages in the Cestino (#378), and nothing takes it back: an
          // Azione that comes late (an older list, a notification) finds the message as gone.
          final forGood = action is DeletePermanently;
          if (forGood && local != Placement.trash.name) continue;
          final key = _key(accountId, messageId, attribute);
          final existing = await (select(intents)..where(key)).getSingleOrNull();
          if (!forGood && existing?.wanted == _deleted) continue;
          final conflict = await (select(
            conflicts,
          )..where(_conflictKey(accountId, messageId, attribute))).getSingleOrNull();
          if (existing != null) {
            await (update(intents)..where(key)).write(
              IntentsCompanion(
                wanted: Value(wanted),
                heldUntil: Value(heldUntil),
                // ponytail: a held Azione over another held one: its Annulla brings back the first, no longer held.
                previous: Value(heldUntil == null ? null : existing.wanted),
              ),
            );
          } else if (conflict != null || local != wanted) {
            final row =
                await (select(messages)
                      ..where((t) => t.accountId.equals(accountId) & t.id.equals(messageId))
                      ..limit(1))
                    .getSingleOrNull();
            await into(intents).insert(
              IntentsCompanion.insert(
                accountId: accountId,
                messageId: messageId,
                attribute: attribute,
                wanted: wanted,
                expected: Value(conflict?.provider ?? local),
                heldUntil: Value(heldUntil),
                rfcMessageId: Value(row?.messageId),
                attempted: const Value(false),
              ),
            );
          } else {
            continue;
          }
          await attributes.write(accountId, messageId, attribute, wanted);
        }
      });

  /// Annulla of [action], held on [messageIds] and still within its window at [now]: each voce leaves the queue and
  /// the message gets back its value here (the one before the held Azione). False when none was still held: the
  /// window ended, or a later Azione replaced it.
  Future<bool> cancelHeld(String accountId, Iterable<String> messageIds, MailAction action, {required int now}) =>
      transaction(() async {
        final attribute = action.attribute;
        var any = false;
        final attributes = attachedDatabase.attributesDao;
        for (final messageId in messageIds) {
          final key = _key(accountId, messageId, attribute);
          final voce =
              await (select(intents)..where(
                    (t) => key(t) & t.wanted.equals(encodeValue(action.wanted)) & t.heldUntil.isBiggerThanValue(now),
                  ))
                  .getSingleOrNull();
          if (voce == null) continue;
          any = true;
          if (voce.previous case final previous?) {
            await (update(intents)..where(key)).write(
              IntentsCompanion(wanted: Value(previous), heldUntil: const Value(null), previous: const Value(null)),
            );
            await attributes.write(accountId, messageId, attribute, previous);
          } else {
            await (delete(intents)..where(key)).go();
            if (await _localBefore(accountId, messageId, attribute, voce) case final value?) {
              await attributes.write(accountId, messageId, attribute, value);
            }
          }
        }
        return any;
      });

  /// The voce reached the Provider as [wanted] (or its message is gone): it leaves, closing the Conflitto it was
  /// queued over. One changed meanwhile stays, now expecting [wanted]: the Provider has it, whatever a sync said
  /// before. Eliminato definitivamente, the message goes from here too; found [gone], only under the id it had:
  /// one with another id, also in the Cestino, was not deleted.
  Future<void> done(String accountId, String messageId, String attribute, String wanted, {bool gone = false}) =>
      transaction(() async {
        final deleted = wanted != _deleted
            ? const <String>[]
            : gone
            ? [messageId]
            : await _deletedHere(accountId, messageId);
        await (delete(conflicts)..where(_conflictKey(accountId, messageId, attribute))).go();
        if (await _drop(accountId, messageId, attribute, wanted) == 0) {
          await (update(
            intents,
          )..where((t) => _key(accountId, messageId, attribute)(t) & t.expected.isNotNull())).write(
            IntentsCompanion(expected: Value(wanted), synced: const Value(null), attempted: const Value(false)),
          );
        } else if (deleted.isNotEmpty) {
          // Its other voci have no message to reach.
          await (delete(intents)..where((t) => t.accountId.equals(accountId) & t.messageId.isIn(deleted))).go();
          await attachedDatabase.messagesDao.applySync(
            accountId,
            SyncBatch(cursor: '', removedMessageIds: deleted),
            saveCursor: false,
          );
        }
      });

  /// The message [messageId] to forget once eliminato definitivamente: under the id a sync gave it since too, as
  /// `notDeletedSql` tells it.
  Future<List<String>> _deletedHere(String accountId, String messageId) async => [
    messageId,
    for (final r in await customSelect(
      'SELECT m.id FROM messages m JOIN intents i ON i.account_id = m.account_id AND i.rfc_message_id = m.message_id '
      "WHERE i.account_id = ?1 AND i.message_id = ?2 AND i.attribute = ?3 AND i.rfc_message_id <> '' "
      'AND NOT EXISTS (SELECT 1 FROM messages o WHERE o.account_id = ?1 AND o.id = ?2) '
      'AND EXISTS (SELECT 1 FROM message_labels l WHERE l.account_id = ?1 AND l.message_id = m.id AND l.label_id = ?4)',
      variables: [
        Variable(accountId),
        Variable(messageId),
        const Variable(placementAttribute),
        const Variable(trashLabelId),
      ],
    ).get())
      r.read<String>('id'),
  ];

  /// A write of the placement voce of [messageId] is about to go: see [Intents.attempted].
  Future<void> attempting(String accountId, String messageId) =>
      (update(intents)..where((t) => _key(accountId, messageId, placementAttribute)(t) & t.attempted.not())).write(
        const IntentsCompanion(attempted: Value(true)),
      );

  /// Elimina definitivamente (#378) deleted nothing: on the Provider the message is at [provider], and here too from
  /// now. The voce leaves and there is nothing to decide, also of a Conflitto before it.
  Future<void> notDeleted(String accountId, String messageId, String provider) => transaction(() async {
    if (await _drop(accountId, messageId, placementAttribute, _deleted) == 0) return;
    await (delete(conflicts)..where(_conflictKey(accountId, messageId, placementAttribute))).go();
    await attachedDatabase.attributesDao.write(accountId, messageId, placementAttribute, provider);
  });

  /// The voce of Elimina definitivamente (#378) becomes an ordinary Elimina, with what it expected and whether a write
  /// may have arrived; the message shows in the Cestino again. A refusal then shows it at [provider], where it is now:
  /// a Conflitto before it is closed. False when no such voce waits.
  Future<bool> onlyDelete(String accountId, String messageId, String provider) => transaction(() async {
    final changed =
        await (update(intents)
              ..where((t) => _key(accountId, messageId, placementAttribute)(t) & t.wanted.equals(_deleted)))
            .write(IntentsCompanion(wanted: Value(encodeValue(Placement.trash)), synced: Value(provider)));
    if (changed == 0) return false;
    await (delete(conflicts)..where(_conflictKey(accountId, messageId, placementAttribute))).go();
    return true;
  });

  /// The voci of Elimina definitivamente of [messageIds] that Svuota Cestino (#378) made and did not send are ordinary
  /// Elimine again, as they were, whether a write may have arrived included; the messages show in the Cestino. With
  /// the message in the Cestino of the Provider already, as far as known here, nothing waits any more.
  Future<void> takeBackForGood(String accountId, Iterable<String> messageIds) => transaction(() async {
    final trash = encodeValue(Placement.trash);
    for (final messageId in messageIds) {
      final voce = await this.voce(accountId, messageId, placementAttribute);
      if (voce == null || voce.wanted != _deleted) continue;
      if (voce.expected == trash && !voce.attempted) {
        await rejected(accountId, messageId, placementAttribute, _deleted);
      } else {
        await (update(
          intents,
        )..where(_key(accountId, messageId, placementAttribute))).write(IntentsCompanion(wanted: Value(trash)));
      }
    }
  });

  Future<int> _drop(String accountId, String messageId, String attribute, String wanted) => (delete(
    intents,
  )..where((t) => _key(accountId, messageId, attribute)(t) & t.wanted.equals(wanted) & t.heldUntil.isNull())).go();

  /// What the message would show here without [voce]: the local version of the Conflitto it was queued over, or the
  /// Provider's latest value (the one synced meanwhile, else the expected one).
  Future<String?> _localBefore(String accountId, String messageId, String attribute, IntentRow voce) async =>
      (await (select(conflicts)..where(_conflictKey(accountId, messageId, attribute))).getSingleOrNull())?.local ??
      voce.synced ??
      voce.expected;

  /// The Provider has [provider], changed elsewhere: the voce becomes a Conflitto and the message keeps [wanted]
  /// here. One changed meanwhile stays queued instead.
  /// [movedTo]: the message has another id now (its old row is gone from here): the Conflitto is kept under it, or
  /// the next sync would close it, and the message there keeps [wanted] too.
  Future<void> conflict(
    String accountId,
    String messageId,
    String attribute,
    String wanted,
    String provider, {
    String? movedTo,
  }) => transaction(() async {
    if (await _drop(accountId, messageId, attribute, wanted) == 0) return;
    final id = movedTo ?? messageId;
    await into(conflicts).insertOnConflictUpdate(
      ConflictsCompanion.insert(
        accountId: accountId,
        messageId: id,
        attribute: attribute,
        local: wanted,
        provider: provider,
      ),
    );
    if (movedTo != null) await attachedDatabase.attributesDao.write(accountId, movedTo, attribute, wanted);
  });

  /// The Provider refused the voce: it leaves the queue and the message gets back the value it had without it.
  /// One changed meanwhile stays, with its local change.
  Future<void> rejected(String accountId, String messageId, String attribute, String wanted) => transaction(() async {
    final voce = await this.voce(accountId, messageId, attribute);
    if (voce == null || await _drop(accountId, messageId, attribute, wanted) == 0) return;
    if (await _localBefore(accountId, messageId, attribute, voce) case final value?) {
      await attachedDatabase.attributesDao.write(accountId, messageId, attribute, value);
    }
  });

  /// True when the message has a queued voce or an open Conflitto: what is stored for it is not the Provider's state.
  Future<bool> touches(String accountId, String messageId) async =>
      await customSelect(
        'SELECT 1 FROM intents WHERE account_id = ?1 AND message_id = ?2 '
        'UNION ALL SELECT 1 FROM conflicts WHERE account_id = ?1 AND message_id = ?2 LIMIT 1',
        variables: [Variable(accountId), Variable(messageId)],
      ).getSingleOrNull() !=
      null;

  /// True when the message has an Etichetta dell'utente: one of the Account's labels (system ones are not there),
  /// or Posticipati (#443), whose label id here is ours: what the user posticipated is organized too.
  Future<bool> hasUserLabel(String accountId, String messageId) async =>
      await customSelect(
        'SELECT 1 FROM message_labels ml LEFT JOIN labels l ON l.account_id = ml.account_id AND l.id = ml.label_id '
        'WHERE ml.account_id = ?1 AND ml.message_id = ?2 AND (l.id IS NOT NULL OR ml.label_id = ?3) LIMIT 1',
        variables: [Variable(accountId), Variable(messageId), const Variable(snoozedLabelId)],
      ).getSingleOrNull() !=
      null;

  /// The Etichettatura automatica (#109) puts [labelId] on the message as [queue] does, unless the message has an
  /// Etichetta dell'utente, is in Spam or in the Cestino (where the Provider moves it, that would take it out) or is
  /// gone, or the Etichetta is no longer automatica with the activation [activatedAt] the classification used: checked
  /// in the same transaction, so what the user did after the classification wins. False when skipped.
  Future<bool> queueAutoLabel(String accountId, String messageId, String labelId, {required int activatedAt}) =>
      transaction(() async {
        final config = autoLabelsOf(await attachedDatabase.postinoSettingsDao.readRow(autoLabelsKey(accountId)));
        final label = config[labelId];
        if (label == null || !label.automatic || label.activatedAt != activatedAt) return false;
        for (final id in const [spamLabelId, trashLabelId]) {
          // Null when the message is gone.
          final there = await attachedDatabase.attributesDao.read(accountId, messageId, labelAttribute(id));
          if (there != encodeValue(false)) return false;
        }
        if (await hasUserLabel(accountId, messageId)) return false;
        await queue(accountId, [messageId], ApplyLabel(labelId));
        return true;
      });

  Expression<bool> Function($IntentsTable) _key(String accountId, String messageId, String attribute) =>
      (t) => t.accountId.equals(accountId) & t.messageId.equals(messageId) & t.attribute.equals(attribute);

  Expression<bool> Function($ConflictsTable) _conflictKey(String accountId, String messageId, String attribute) =>
      (t) => t.accountId.equals(accountId) & t.messageId.equals(messageId) & t.attribute.equals(attribute);

  /// Removes the Account's queued Azioni (Rimozione di un Account, #174).
  Future<void> deleteByAccount(String accountId) => (delete(intents)..where((t) => t.accountId.equals(accountId))).go();
}

/// What a voce of Elimina definitivamente wants.
final _deleted = encodeValue(Placement.deleted);
