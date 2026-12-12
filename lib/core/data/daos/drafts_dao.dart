import 'package:drift/drift.dart';

import '../../domain/draft_content.dart';
import '../../domain/message.dart';
import '../postino_database.dart';
import '../tables/accounts_table.dart';
import '../tables/bodies_table.dart';
import '../tables/drafts_table.dart';
import '../tables/message_labels_table.dart';
import '../tables/messages_table.dart';

part 'drafts_dao.g.dart';

/// SQL: the message `m` carries the DRAFT label.
const _inFolder =
    'EXISTS (SELECT 1 FROM message_labels l WHERE l.account_id = m.account_id '
    "AND l.message_id = m.id AND l.label_id = '$draftLabelId')";

@DriftAccessor(tables: [Drafts, Accounts, Messages, MessageLabels, Bodies])
class DraftsDao(super.attachedDatabase) extends DatabaseAccessor<PostinoDatabase> with _$DraftsDaoMixin {
  /// Writes the content and marks the Bozza pending; the synced and remoteKnown marks stay.
  /// [updatedAt] is also the version the ack matches, so it is bumped past the previous save's when the clock has not moved.
  /// False, and nothing written, when the Account is no longer here (removed meanwhile, ADR 0016).
  // ponytail: a version in the timestamp, no revision column; a clock set back keeps counting up from the last save.
  Future<bool> save(String accountId, OutgoingMessage draft, {required int updatedAt}) => transaction(() async {
    if (!await attachedDatabase.accountsDao.exists(accountId)) return false;
    final prev = (await byId(accountId, draft.messageId))?.updatedAt;
    if (prev != null && updatedAt <= prev) updatedAt = prev + 1;
    final content = DraftsCompanion(
      recipients: Value(draft.to.join('\n')),
      cc: Value(draft.cc.join('\n')),
      bcc: Value(draft.bcc.join('\n')),
      subject: Value(draft.subject),
      body: Value(draft.body),
      inReplyTo: Value(draft.inReplyTo),
      references: Value(_references(draft)),
      conversationId: Value(draft.conversationId),
      attachments: Value(draft.attachments),
      updatedAt: Value(updatedAt),
      pending: const Value(true),
    );
    await into(drafts).insert(
      DraftsCompanion.insert(
        accountId: accountId,
        messageId: draft.messageId,
        recipients: draft.to.join('\n'),
        cc: draft.cc.join('\n'),
        bcc: draft.bcc.join('\n'),
        subject: draft.subject,
        body: draft.body,
        inReplyTo: Value(draft.inReplyTo),
        references: Value(_references(draft)),
        conversationId: Value(draft.conversationId),
        attachments: Value(draft.attachments),
        updatedAt: updatedAt,
        pending: true,
        synced: false,
        remoteKnown: false,
      ),
      onConflict: DoUpdate((_) => content),
    );
    return true;
  });

  /// A Bozza taken over from the Provider (another client's, or a newer version of one here with nothing
  /// pending): already synced, nothing pending, its content the expected one (#149); it replaces the local row.
  /// False, and nothing written, when the Account is no longer here (removed meanwhile, ADR 0016).
  Future<bool> adopt(String accountId, OutgoingMessage draft, {required int updatedAt}) => transaction(() async {
    if (!await attachedDatabase.accountsDao.exists(accountId)) return false;
    await into(drafts).insert(
      DraftsCompanion.insert(
        accountId: accountId,
        messageId: draft.messageId,
        recipients: draft.to.join('\n'),
        cc: draft.cc.join('\n'),
        bcc: draft.bcc.join('\n'),
        subject: draft.subject,
        body: draft.body,
        inReplyTo: Value(draft.inReplyTo),
        references: Value(_references(draft)),
        conversationId: Value(draft.conversationId),
        attachments: Value(draft.attachments),
        updatedAt: updatedAt,
        pending: false,
        synced: true,
        remoteKnown: true,
        expected: Value(DraftContent.of(draft).fingerprint),
      ),
      mode: InsertMode.insertOrReplace,
    );
    return true;
  });

  static String? _references(OutgoingMessage d) => d.references.isEmpty ? null : d.references.join('\n');

  Future<DraftRow?> byId(String accountId, String messageId) =>
      (select(drafts)..where((t) => t.accountId.equals(accountId) & t.messageId.equals(messageId))).getSingleOrNull();

  /// The ids of the files from the device (#416) the Bozze of every Account name: the launch keeps their copies.
  Future<Set<String>> deviceAttachmentIds() async => {
    for (final d in await select(drafts).get())
      for (final a in d.attachments ?? const <ForwardedAttachment>[])
        if (a.fromDevice) a.attachment.id,
  };

  /// The Account's local Bozze, newest first.
  Stream<List<DraftRow>> watch(String accountId) =>
      (select(drafts)
            ..where((t) => t.accountId.equals(accountId))
            ..orderBy([(t) => OrderingTerm.desc(t.updatedAt)]))
          .watch();

  /// What the Bozze folder shows: the local rows (as messages: id and Conversazione are the Message-ID, the body
  /// stands as snippet) and the Provider's DRAFT messages without a local row, newest first; `local` tells them apart.
  Stream<List<(MessageRow, bool local)>> watchAll(String accountId) => customSelect(
    'SELECT d.account_id, d.message_id AS id, d.message_id, d.message_id AS conversation_id, '
    'a.address AS sender, NULL AS sender_name, d.recipients, d.cc, d.bcc, d.subject, d.body AS snippet, '
    'd.updated_at AS date, 1 AS is_read, 0 AS is_starred, 1 AS local '
    'FROM drafts d JOIN accounts a ON a.id = d.account_id WHERE d.account_id = ?1 '
    // Queued to send (also failed: Inviati reopens those through cancelSend, which removes the row first): not editable here.
    'AND d.message_id NOT IN (SELECT message_id FROM outbox WHERE account_id = ?1) '
    'UNION ALL '
    'SELECT m.account_id, m.id, m.message_id, m.conversation_id, m.sender, m.sender_name, '
    'm.recipients, m.cc, m.bcc, m.subject, m.snippet, m.date, m.is_read, m.is_starred, 0 '
    // A Bozza without a Message-ID cannot be addressed (route, update): not listed.
    "FROM messages m WHERE m.account_id = ?1 AND m.message_id <> '' AND $_inFolder "
    'AND m.message_id NOT IN (SELECT message_id FROM drafts WHERE account_id = ?1) '
    'AND m.message_id NOT IN (SELECT message_id FROM outbox WHERE account_id = ?1) '
    'ORDER BY date DESC',
    variables: [Variable(accountId)],
    readsFrom: {drafts, accounts, messages, messageLabels, attachedDatabase.outbox},
  ).watch().map((rows) => [for (final r in rows) (messages.map(r.data), r.read<bool>('local'))]);

  /// The Provider's DRAFT message with this Message-ID, with its body if downloaded.
  Future<(MessageRow, BodyRow?)?> remote(String accountId, String messageId) async {
    final m = alias(messages, 'm');
    final b = bodies;
    final r =
        await (select(m).join([leftOuterJoin(b, b.accountId.equalsExp(m.accountId) & b.messageId.equalsExp(m.id))])
              ..where(
                m.accountId.equals(accountId) & m.messageId.equals(messageId) & const CustomExpression<bool>(_inFolder),
              )
              ..limit(1))
            .getSingleOrNull();
    return r == null ? null : (r.readTable(m), r.readTableOrNull(b));
  }

  /// Whether another message of the Account shares the Conversazione of Provider message [id].
  Future<bool> hasSiblings(String accountId, String id) async {
    final m = alias(messages, 'm');
    final o = alias(messages, 'o');
    final r =
        await (select(m).join([
                innerJoin(
                  o,
                  o.accountId.equalsExp(m.accountId) &
                      o.conversationId.equalsExp(m.conversationId) &
                      o.id.equalsExp(m.id).not(),
                ),
              ])
              ..where(m.accountId.equals(accountId) & m.id.equals(id))
              ..limit(1))
            .get();
    return r.isNotEmpty;
  }

  /// The Bozze to upload; one in Conflitto waits for the user's choice (#149).
  Future<List<DraftRow>> pending(String accountId) => (select(
    drafts,
  )..where((t) => t.accountId.equals(accountId) & t.pending.equals(true) & t.conflict.isNull())).get();

  /// The content of [updatedAt] reached the Provider: the Bozza exists there from now on (the next save is an
  /// update, also when it was edited meanwhile), and is no longer pending unless edited meanwhile.
  /// The ack proves the Provider has it, so it is remoteKnown too: if it is sent or deleted elsewhere before
  /// a sync lists it, the next [reconcile] still drops it. Its [fingerprint] is the next expected value (#149).
  Future<void> synced(String accountId, String messageId, int updatedAt, String fingerprint) => transaction(() async {
    Expression<bool> row(Drafts t) => t.accountId.equals(accountId) & t.messageId.equals(messageId);
    await (update(drafts)..where(row)).write(
      DraftsCompanion(synced: const Value(true), remoteKnown: const Value(true), expected: Value(fingerprint)),
    );
    await (update(
      drafts,
    )..where((t) => row(t) & t.updatedAt.equals(updatedAt))).write(const DraftsCompanion(pending: Value(false)));
  });

  Future<void> remove(String accountId, String messageId) =>
      (delete(drafts)..where((t) => t.accountId.equals(accountId) & t.messageId.equals(messageId))).go();

  /// The remote copy is gone: the Bozza goes back to new and pending, so the next upload creates it.
  Future<void> forgetRemote(String accountId, String messageId) =>
      (update(drafts)..where((t) => t.accountId.equals(accountId) & t.messageId.equals(messageId))).write(
        const DraftsCompanion(
          pending: Value(true),
          synced: Value(false),
          remoteKnown: Value(false),
          expected: Value(null),
          conflict: Value(null),
        ),
      );

  /// The Provider has [provider], changed elsewhere (#149): the Bozza is in Conflitto, its content here kept.
  Future<void> conflict(String accountId, String messageId, DraftContent provider) =>
      (update(drafts)..where((t) => t.accountId.equals(accountId) & t.messageId.equals(messageId))).write(
        DraftsCompanion(conflict: Value(provider)),
      );

  /// The Bozze in Conflitto (#149), of every Account or only of [accountId].
  Stream<List<DraftRow>> watchConflicts({String? accountId}) =>
      (select(drafts)..where(
            (t) => t.conflict.isNotNull() & (accountId == null ? const Constant(true) : t.accountId.equals(accountId)),
          ))
          .watch();

  /// Closes the Conflitto of the Bozza (#149). [keepMine]: the Provider's version becomes the expected one, so the
  /// replay overwrites it (and a further change elsewhere is a new Conflitto); otherwise the Bozza takes it, synced.
  /// False when it was no longer open.
  Future<bool> resolve(String accountId, String messageId, {required bool keepMine}) => transaction(() async {
    final d = await byId(accountId, messageId);
    final provider = d?.conflict;
    if (provider == null) return false;
    Expression<bool> row(Drafts t) => t.accountId.equals(accountId) & t.messageId.equals(messageId);
    final expected = Value(provider.fingerprint);
    await (update(drafts)..where(row)).write(
      keepMine
          ? DraftsCompanion(conflict: const Value(null), expected: expected, pending: const Value(true))
          : DraftsCompanion(
              conflict: const Value(null),
              expected: expected,
              pending: const Value(false),
              recipients: Value(provider.to.join('\n')),
              cc: Value(provider.cc.join('\n')),
              bcc: Value(provider.bcc.join('\n')),
              subject: Value(provider.subject),
              body: Value(provider.body),
            ),
    );
    return true;
  });

  /// Moves the local Bozza to [to], as new on the Provider; false when there is none.
  Future<bool> rekey(String accountId, String from, String to) => transaction(() async {
    final d = await byId(accountId, from);
    if (d == null) return false;
    await into(drafts).insert(
      d.copyWith(
        messageId: to,
        pending: true,
        synced: false,
        remoteKnown: false,
        expected: const Value(null),
        conflict: const Value(null),
      ),
    );
    await remove(accountId, from);
    return true;
  });

  /// After a sync: a Bozza the Provider lists as DRAFT is remoteKnown; one it listed before and no longer
  /// does, with nothing pending here (or in Conflitto, #149: its edit here is dropped as well) and not queued to
  /// send, was deleted or sent elsewhere, so it goes.
  // ponytail: a small window if the Gmail history brings the deletion and the new version in different batches.
  Future<void> reconcile(String accountId) => transaction(() async {
    const inFolder =
        'message_id IN (SELECT m.message_id FROM messages m '
        'WHERE m.account_id = ?1 AND $_inFolder)';
    await customUpdate(
      'UPDATE drafts SET remote_known = 1 WHERE account_id = ?1 AND $inFolder',
      variables: [Variable(accountId)],
      updates: {drafts},
    );
    await customUpdate(
      'DELETE FROM drafts WHERE account_id = ?1 AND (pending = 0 OR conflict IS NOT NULL) AND remote_known = 1 '
      'AND NOT $inFolder '
      'AND message_id NOT IN (SELECT message_id FROM outbox WHERE account_id = ?1)',
      variables: [Variable(accountId)],
      updates: {drafts},
      updateKind: UpdateKind.delete,
    );
  });

  /// Removes the Account's Bozze (Rimozione di un Account, #174).
  Future<void> deleteByAccount(String accountId) => (delete(drafts)..where((t) => t.accountId.equals(accountId))).go();
}
