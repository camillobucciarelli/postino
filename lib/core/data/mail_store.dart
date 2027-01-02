import 'package:injectable/injectable.dart';

import '../domain/account.dart';
import '../domain/conflict.dart';
import '../domain/draft_conflict.dart';
import '../domain/draft_content.dart';
import '../domain/html_text.dart';
import '../domain/inbox_repository.dart';
import '../domain/mail_action.dart';
import '../domain/mail_provider.dart';
import '../domain/message.dart';
import '../domain/outbox_repository.dart';
import 'action_codec.dart';
import 'daos/messages_dao_notifications.dart';
import 'outbox_store.dart';
import 'postino_database.dart';
import 'row_mappers.dart';
import 'rules/rules_cache.dart';
import 'rules/rules_server_store.dart';
import 'search_index.dart';
import 'snooze_store.dart';
import 'trash_store.dart';

/// A voce of the offline queue, decoded: `expected` null forces the write.
typedef QueuedAction = ({String messageId, MailAction action, Object? expected});

@lazySingleton
class MailStore(final PostinoDatabase _db) implements InboxRepository {
  /// The momenti di ritorno of the Conversazioni posticipate (#443).
  late final snoozes = SnoozeStore(_db);

  /// What Svuota Cestino reads and writes here (#378).
  late final trash = TrashStore(_db);

  Future<void> addAccount(Account a) => _db.accountsDao.upsert(a);

  Future<List<Account>> accounts() async => [for (final r in await _db.accountsDao.byPosition()) accountOf(r)];

  Future<void> setStatus(String accountId, AccountStatus status) => _db.accountsDao.setStatus(accountId, status);

  /// Deletes the Account and everything of it here, in one transaction (#174): messages, bodies, Etichette, Bozze,
  /// queued Azioni and Conflitti, outbox, embeddings. Nothing reaches the Provider. Its synced Impostazioni di Postino
  /// (the Etichette automatiche) become tombstones dated [at] (ADR 0016): the removal reaches every device.
  Future<void> removeAccount(String accountId, {required DateTime at}) async {
    await _db.transaction(() async {
      await _db.postinoSettingsDao.tombstoneAccount(accountId, at: at);
      await deleteAccountRows(accountId);
    });
    await optimizeSearch();
  }

  /// The index entries went with the messages (triggers); after the commit of a removal, so the write lock is not
  /// held while the segments merge: this wipes them from the file.
  Future<void> optimizeSearch() => _db.searchDao.optimize();

  /// Deletes the Account and everything of it here, as [removeAccount] does, but writes no tombstone: for a removal
  /// that came from another device (ADR 0016). The caller holds the transaction.
  Future<void> deleteAccountRows(String accountId) async {
    for (final delete in [
      _db.messagesDao.deleteByAccount,
      _db.bodiesDao.deleteByAccount,
      _db.labelsDao.deleteByAccount,
      _db.intentsDao.deleteByAccount,
      _db.conflictsDao.deleteByAccount,
      _db.draftsDao.deleteByAccount,
      _db.outboxDao.deleteByAccount,
      _db.messageEmbeddingsDao.deleteByAccount,
      snoozes.forgetPendingReturns,
      RulesCache(_db).forget,
      RulesServerStore(_db).forget,
      _db.accountsDao.deleteByAccount,
    ]) {
      await delete(accountId);
    }
  }

  /// Drops what the Account would still send to the Provider (queued Azioni, outbox) at once, ahead of the removal
  /// (#174): a send already running finds its next row gone and sends nothing more. The Bozze stay until the
  /// removal: an upload in flight would read a missing one as «delete it on the Provider».
  Future<void> dropQueue(String accountId) => _db.transaction(() async {
    await _db.intentsDao.deleteByAccount(accountId);
    await _db.outboxDao.deleteByAccount(accountId);
  });

  Stream<List<Account>> watchAccounts() =>
      _db.accountsDao.watchByPosition().map((rows) => [for (final r in rows) accountOf(r)]);

  Future<String?> cursor(String accountId) => _db.messagesDao.cursor(accountId);

  /// True when the Account already has the message with Provider id [id].
  Future<bool> hasMessage(String accountId, String id) => _db.messagesDao.exists(accountId, id);

  /// Of [messageIds] (Message-IDs, the empty ones ignored), those the Account has under some id, Inviati and Bozze
  /// apart: what a move to another folder looks like where the move changes the id (IMAP).
  Future<Set<String>> copies(String accountId, Iterable<String> messageIds) =>
      _db.messagesDao.heldMessageIds(accountId, {...messageIds}..remove(''));

  /// The Provider ids of the Account's stored messages.
  Future<List<String>> messageIds(String accountId) => _db.messagesDao.ids(accountId);

  /// The Account's stored messages sent from [since] on, and those with a Message-ID of [messageIds], without their
  /// Etichette: where an adapter finds the Conversazione of a reply when it has no time to ask the Provider (#427).
  Future<List<Message>> headers(String accountId, {required DateTime since, required Set<String> messageIds}) async => [
    for (final r in await _db.messagesDao.headers(accountId, since: since, messageIds: messageIds))
      messageOf(r, const []),
  ];

  /// The Message-ID (RFC 5322) of the message with Provider id [id]: how an adapter finds it again once its id is gone.
  /// A sync may have removed the message from here (it moved); the voce queued over it kept its Message-ID.
  Future<String?> rfcMessageId(String accountId, String id) async =>
      await _db.messagesDao.rfcMessageId(accountId, id) ?? await _db.intentsDao.rfcMessageId(accountId, id);

  /// The stored message with Provider id [id], as the Provider last said it: null when the Account has none, or when a
  /// queued Azione or an open Conflitto overlays it (what it shows is not the Provider's state, so a sync downloads it).
  /// [withBody]: null too when its body is not stored. One transaction: an Azione queued meanwhile is not read as the Provider's.
  Future<Message?> settledMessage(String accountId, String id, {bool withBody = false}) => _db.transaction(() async {
    if (await _db.intentsDao.touches(accountId, id)) return null;
    final r = await _db.messagesDao.watchOne(accountId, id).first;
    if (r == null || withBody && !await _db.bodiesDao.has(accountId, id)) return null;
    // As the Provider names it: the changes it reports are on its own ids, Posticipati included (#443).
    final snoozedId = r.$2.contains(snoozedLabelId)
        ? (await _db.labelsDao.all(accountId)).where((l) => isSnoozedName(l.name)).firstOrNull?.id
        : null;
    return messageOf(r.$1, [for (final l in r.$2) l == snoozedLabelId ? snoozedId ?? l : l]);
  });

  /// The messages of [messages] the Account does not have yet.
  Future<List<Message>> unknown(String accountId, List<Message> messages) async => [
    for (final m in messages)
      if (!await hasMessage(accountId, m.id)) m,
  ];

  /// [fullSnapshot]: the batch is the Account's whole state, so cached messages absent from it are gone from the Provider.
  /// Nothing is written for an Account removed meanwhile (ADR 0016): a sync in flight does not bring its mail back.
  /// False, and nothing written, when it was removed.
  /// The bodies' text for the search index is made first, outside the transaction (#221).
  Future<bool> applySync(String accountId, SyncBatch batch, {bool fullSnapshot = false}) async {
    final texts = await searchableTextsOf(batch.bodies);
    return _db.transaction(() async {
      if (!await _db.accountsDao.exists(accountId)) return false;
      await _db.messagesDao.applySync(accountId, batch, fullSnapshot: fullSnapshot, bodyTexts: texts);
      // ponytail: only here, a page of Conversazione says nothing about the Bozze. A window remains if the Gmail
      // history does not list the new DRAFT yet: the acknowledged row goes, and comes back with the next sync.
      await _db.draftsDao.reconcile(accountId);
      return true;
    });
  }

  /// A page of the initial sync: stored right away, without touching the cursor.
  /// Nothing, as in [applySync], for an Account removed meanwhile.
  Future<void> applyPage(String accountId, List<Message> messages, Map<String, MessageBody> bodies) async {
    final texts = await searchableTextsOf(bodies);
    return _db.transaction(() async {
      if (!await _db.accountsDao.exists(accountId)) return;
      await _db.messagesDao.applySync(
        accountId,
        SyncBatch(cursor: '', messages: messages, bodies: bodies),
        saveCursor: false,
        bodyTexts: texts,
      );
    });
  }

  @override
  Stream<List<InboxEntry>> watchUnifiedInbox() => _entries(null, inboxLabelId);

  @override
  Stream<List<InboxEntry>> watchMessages(String accountId, String labelId) => _entries(accountId, labelId);

  Stream<List<InboxEntry>> _entries(String? accountId, String labelId) => _db.messagesDao
      .watchMessages(accountId: accountId, labelId: labelId)
      .map((rows) => inOrderOf(labelId, inboxEntriesOf(rows)));

  @override
  Stream<List<ConversationMessage>> watchConversation(String accountId, String conversationId, {String? view}) => _db
      .messagesDao
      .watchConversation(accountId, conversationId, view: view)
      .map(
        (rows) => [
          for (final (m, b, labelIds) in rows) (message: messageOf(m, labelIds), body: b == null ? null : bodyOf(b)),
        ],
      );

  @override
  Future<bool> onlyInSpam(String accountId, String conversationId) =>
      _db.messagesDao.onlyInSpam(accountId, conversationId);

  @override
  Stream<Message?> watchMessage(String accountId, String messageId) =>
      _db.messagesDao.watchOne(accountId, messageId).map((r) => r == null ? null : messageOf(r.$1, r.$2));

  /// Nothing, as in [applySync], for an Account removed meanwhile.
  Future<void> saveBody(String accountId, String messageId, MessageBody body) async {
    final text = (await searchableTexts([body])).single;
    return _db.transaction(() async {
      if (await _db.accountsDao.exists(accountId)) await _db.bodiesDao.saveBody(accountId, messageId, body, text: text);
    });
  }

  /// Marks the Conversazione's unread messages read here and queues the Azione (ADR 0008): only those [view] shows.
  Future<void> markConversationRead(String accountId, String conversationId, {String? view}) async =>
      queue(accountId, await _db.messagesDao.unreadIn(accountId, conversationId, view: view), const MarkRead());

  /// Applies [action] to the messages here at once and queues it (ADR 0008), in one transaction;
  /// [heldUntil] keeps the voci «trattenute» until then (their Annulla is still offered).
  Future<void> queue(String accountId, Iterable<String> messageIds, MailAction action, {DateTime? heldUntil}) =>
      _db.intentsDao.queue(accountId, messageIds, action, heldUntil: heldUntil?.millisecondsSinceEpoch);

  /// An Azione of the user at [at]: [queue], and the momento di ritorno it sets or clears (#443), in one transaction.
  Future<void> act(
    String accountId,
    Iterable<String> messageIds,
    MailAction action, {
    required DateTime at,
    DateTime? heldUntil,
  }) => _db.transaction(() async {
    await queue(accountId, messageIds, action, heldUntil: heldUntil);
    await snoozes.queued(accountId, messageIds, action, at: at, heldUntil: heldUntil);
  });

  /// Annulla of a «trattenuta» Azione: out of the queue, the messages and their momento di ritorno back as they were.
  /// False when none was held.
  Future<bool> cancelHeld(String accountId, Iterable<String> messageIds, MailAction action, DateTime now) =>
      _db.transaction(() async {
        final held = await _db.intentsDao.cancelHeld(accountId, messageIds, action, now: now.millisecondsSinceEpoch);
        // A Posticipa on what waits already changes its momento only: nothing of it is in the queue.
        return await snoozes.cancelled(accountId, messageIds, action, now: now) || held;
      });

  /// The Account's voci to replay at [now], decoded; the «trattenute» ones wait for their deadline. Elimina
  /// definitivamente goes first: an Etichetta put on the message before may be a folder, and take it out of the
  /// Cestino.
  Future<List<QueuedAction>> pendingActions(String accountId, DateTime now) async {
    final all = [
      for (final r in await _db.intentsDao.pending(accountId, now: now.millisecondsSinceEpoch)) _queuedOf(r),
    ];
    bool forGood(QueuedAction q) => q.action is DeletePermanently;
    return [...all.where(forGood), ...all.where((q) => !forGood(q))];
  }

  /// The voce of [q] as it is now, about to be sent: null when it left the queue meanwhile (a Conflitto resolved,
  /// an Annulla) or is held again.
  Future<QueuedAction?> currentAction(String accountId, QueuedAction q) async =>
      switch (await _db.intentsDao.voce(accountId, q.messageId, q.action.attribute)) {
        final r? when r.heldUntil == null => _queuedOf(r),
        _ => null,
      };

  static QueuedAction _queuedOf(IntentRow r) => (
    messageId: r.messageId,
    action: actionOf(r.attribute, r.wanted),
    expected: switch (r.expected) {
      final e? => decodeValue(r.attribute, e),
      null => null,
    },
  );

  /// The voce reached the Provider, or its message is [gone]: it leaves the queue unless changed meanwhile.
  Future<void> actionDone(String accountId, QueuedAction q, {bool gone = false}) =>
      _db.intentsDao.done(accountId, q.messageId, q.action.attribute, encodeValue(q.action.wanted), gone: gone);

  /// A write that moves the message of [q] is about to go: from now its voce may have reached the Provider, until an
  /// answer says so.
  Future<void> moveAttempted(String accountId, QueuedAction q) => _db.intentsDao.attempting(accountId, q.messageId);

  /// Whether a move of the voce of [q] may have reached the Provider already, with no answer.
  Future<bool> mayHaveMoved(String accountId, QueuedAction q) async =>
      (await _db.intentsDao.voce(accountId, q.messageId, placementAttribute))?.attempted ?? true;

  /// The Provider has [provider], changed elsewhere: the voce becomes a Conflitto, the local version stays.
  /// [movedTo]: the id the message has now, when the voce was queued under an older one.
  Future<void> actionConflict(String accountId, QueuedAction q, Object provider, {String? movedTo}) =>
      _db.intentsDao.conflict(
        accountId,
        q.messageId,
        q.action.attribute,
        encodeValue(q.action.wanted),
        encodeValue(provider),
        movedTo: movedTo,
      );

  /// Elimina definitivamente [q] may find a message restored elsewhere, now at [provider] (#378): from now its voce is
  /// an ordinary Elimina. False when it no longer waits.
  Future<bool> onlyDelete(String accountId, QueuedAction q, Object provider) =>
      _db.intentsDao.onlyDelete(accountId, q.messageId, encodeValue(provider));

  /// Elimina definitivamente [q] deleted nothing (#378): the message is at [provider] there, and here again.
  Future<void> notDeleted(String accountId, QueuedAction q, Object provider) =>
      _db.intentsDao.notDeleted(accountId, q.messageId, encodeValue(provider));

  /// Whether [q] was the return of a Conversazione posticipata (#443), not an Azione of the user. Then nothing of it
  /// goes on: the message is where the Provider has it ([providerValue], when not in the posta in arrivo), and it is
  /// not marked da leggere again, as the user may have read it where it came back first.
  Future<bool> returnedElsewhere(String accountId, QueuedAction q, {Object? providerValue}) =>
      _db.transaction(() async {
        // Posticipata here without reaching the Provider, it never left the posta in arrivo: nobody brought it back.
        if (q.action is! Restore || q.expected != Placement.snoozed) return false;
        final conversationId = await _db.messagesDao.conversationOf(accountId, q.messageId);
        if (conversationId == null) return false;
        if ((await snoozes.of(accountId))[conversationId]?.returnedAt == null) return false;
        await actionDone(accountId, q);
        const unread = MarkUnread();
        await _db.intentsDao.rejected(accountId, q.messageId, unread.attribute, encodeValue(unread.wanted));
        if (providerValue != null) {
          await _db.attributesDao.write(accountId, q.messageId, placementAttribute, encodeValue(providerValue));
        }
        return true;
      });

  /// The Provider refused the voce: it leaves the queue and the change is undone here.
  Future<void> actionRejected(String accountId, QueuedAction q) async {
    await _db.intentsDao.rejected(accountId, q.messageId, q.action.attribute, encodeValue(q.action.wanted));
    if (q.action is! Restore) return;
    // The return of a Conversazione posticipata (#443) is tried once: refused, it would be again.
    final conversationId = await _db.messagesDao.conversationOf(accountId, q.messageId);
    final snoozed = (await snoozes.of(accountId))[conversationId];
    if (snoozed?.returnedAt != null) await snoozes.concluded(accountId, conversationId!, snoozed!);
  }

  @override
  Stream<List<Conflict>> watchConflicts({String? accountId}) => _db.conflictsDao
      .watch(accountId: accountId)
      .map(
        (rows) => [
          for (final r in rows)
            Conflict(
              accountId: r.accountId,
              messageId: r.messageId,
              local: actionOf(r.attribute, r.local),
              provider: decodeValue(r.attribute, r.provider),
            ),
        ],
      );

  /// Closes [c]: «tieni la mia» ([keepMine]) queues its Azione again, forced; otherwise the message takes the
  /// Provider's value here. False when it was no longer open.
  Future<bool> resolveConflict(Conflict c, {required bool keepMine}) => keepMine
      ? _db.conflictsDao.keepMine(c.accountId, c.messageId, c.local.attribute)
      : _db.conflictsDao.keepProvider(c.accountId, c.messageId, c.local.attribute);

  @override
  Stream<List<DraftConflict>> watchDraftConflicts({String? accountId}) => _db.draftsDao
      .watchConflicts(accountId: accountId)
      .map(
        (rows) => [
          for (final r in rows)
            DraftConflict(
              accountId: r.accountId,
              messageId: r.messageId,
              mine: DraftContent(
                to: lines(r.recipients),
                cc: lines(r.cc),
                bcc: lines(r.bcc),
                subject: r.subject,
                body: r.body,
              ),
              provider: r.conflict!,
            ),
        ],
      );

  /// Closes the Conflitto of a Bozza (#149): «La tua» ([keepMine]) queues it again, over the Provider's version;
  /// otherwise the Bozza takes the Provider's. False when it was no longer open.
  Future<bool> resolveDraftConflict(DraftConflict c, {required bool keepMine}) =>
      _db.draftsDao.resolve(c.accountId, c.messageId, keepMine: keepMine);

  /// An Etichetta just created on the Provider, listed before the next sync brings it.
  /// Nothing, as in [applySync], for an Account removed meanwhile.
  Future<void> saveLabel(String accountId, Label label) => _db.transaction(() async {
    if (await _db.accountsDao.exists(accountId)) await _db.labelsDao.upsert(accountId, label);
  });

  @override
  Stream<List<Message>> watchDrafts(String accountId) => _db.draftsDao
      .watchAll(accountId)
      .map(
        (rows) => [
          for (final (r, local) in rows) messageOf(r, const [draftLabelId], local ? listSnippet(r.snippet) : null),
        ],
      );

  /// Another isolate (the WorkManager sender) may have written the file: the streams read it again.
  void refreshAfterExternalWrites() => _db.markTablesUpdated(_db.allTables);

  @override
  Stream<List<OutgoingEntry>> watchOutbox(String accountId) => Stream.fromFuture(addressOf(_db, accountId)).asyncExpand(
    // The Account removed meanwhile: an empty outbox.
    (from) => from == null
        ? Stream.value(const <OutgoingEntry>[])
        : _db.outboxDao
              .watch(accountId)
              .map(
                (rows) => [
                  for (final r in rows)
                    OutgoingEntry(
                      message: OutgoingMessage(
                        messageId: r.messageId,
                        from: from,
                        to: lines(r.recipients),
                        cc: lines(r.cc),
                        bcc: lines(r.bcc),
                        subject: r.subject,
                        body: r.body,
                      ),
                      sendAfter: r.sendAfter,
                      failed: r.failed,
                    ),
                ],
              ),
  );

  @override
  Stream<Set<(String, String)>> watchUnreadFolders() => _db.messagesDao.watchUnreadFolders();

  @override
  Stream<List<Label>> watchLabels(String accountId) => _db.labelsDao
      .watchLabels(accountId)
      .map((rows) => [for (final r in rows) Label(id: r.id, name: r.name, kind: r.kind)]);

  @override
  Stream<Map<String, List<Label>>> watchAllLabels() => _db.labelsDao.watchAll().map((rows) {
    final by = <String, List<Label>>{};
    for (final r in rows) {
      (by[r.accountId] ??= []).add(Label(id: r.id, name: r.name, kind: r.kind));
    }
    return by;
  });
}

@module
abstract class MailStoreModule() {
  /// The UI sees the store only through [InboxRepository].
  @lazySingleton
  InboxRepository inboxRepository(MailStore store) => store;

  /// The engine writes the offline queue only through [OutboxRepository].
  @lazySingleton
  OutboxRepository outboxRepository(OutboxStore store) => store;
}
