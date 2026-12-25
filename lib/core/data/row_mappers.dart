import '../domain/account.dart';
import '../domain/inbox_repository.dart' show InboxEntry;
import '../domain/message.dart';
import 'postino_database.dart';
import 'snoozed_json.dart';

/// Database rows to domain values, shared by the stores.
Account accountOf(AccountRow r) =>
    Account(id: r.id, address: r.address, provider: r.provider, color: r.color, position: r.position, status: r.status);

/// [labelIds]: only where they are read (an open Conversazione); lists pass the inbox.
Message messageOf(MessageRow r, [List<String> labelIds = const [inboxLabelId], String? snippet]) => Message(
  id: r.id,
  messageId: r.messageId,
  conversationId: r.conversationId,
  labelIds: labelIds,
  isRead: r.isRead,
  isStarred: r.isStarred,
  from: r.sender,
  fromName: r.senderName,
  to: lines(r.recipients),
  cc: lines(r.cc),
  bcc: lines(r.bcc),
  subject: r.subject,
  snippet: snippet ?? r.snippet,
  date: DateTime.fromMillisecondsSinceEpoch(r.date, isUtc: true),
  replyTo: r.replyTo,
  references: lines(r.references ?? ''),
  hasAttachments: r.hasAttachments,
);

/// A message as a view lists it: its Account, its label ids, whether the view shows it, and the voce of its Posticipa.
typedef ListedMessage = ({AccountRow account, MessageRow message, List<String> labelIds, bool shown, String? snoozed});

/// One row per Conversazione of [rows], which come newest first: the first of each Conversazione is its latest message, and keeps the order. The row is made of the
/// messages the view shows only (`MessagesDao.inView`), as the Conversazione opened from it.
// ponytail: grouped in Dart over every message of the listed Conversazioni; a GROUP BY if big inboxes get slow.
List<InboxEntry> inboxEntriesOf(List<ListedMessage> rows) {
  final groups = <(String, String), List<ListedMessage>>{};
  // What the Conversazione opened from the view shows; its place too follows its latest message shown.
  for (final r in rows) {
    if (r.shown) (groups[(r.account.id, r.message.conversationId)] ??= []).add(r);
  }
  return [
    for (final g in groups.values)
      InboxEntry(
        account: accountOf(g.first.account),
        // The Conversazione's labels: those of any of its messages shown.
        message: messageOf(g.first.message, {for (final r in g) ...r.labelIds}.toList()),
        ownLabelIds: g.first.labelIds.toList(),
        count: g.length,
        unread: g.any((r) => !r.message.isRead),
        snoozed: decodeSnoozed(g.first.snoozed),
      ),
  ];
}

/// [entries] of the view [labelId] in its order: they come by the date of their latest message, but a Conversazione
/// posticipata (#443) is in the posta in arrivo at the time it came back, and in Posticipati by its momento di
/// ritorno, the nearest first (one with none, posticipata on a device that does not share it, last).
List<InboxEntry> inOrderOf(String labelId, List<InboxEntry> entries) {
  if (labelId == inboxLabelId && entries.any((e) => e.snoozed?.returnedAt != null)) {
    DateTime at(InboxEntry e) => switch (e.snoozed?.returnedAt) {
      final back? when back.isAfter(e.message.date) => back,
      _ => e.message.date,
    };
    return _sorted(entries, (a, b) => at(b).compareTo(at(a)));
  }
  if (labelId != snoozedLabelId) return entries;
  return _sorted(
    entries,
    (a, b) => switch ((a.snoozed?.until, b.snoozed?.until)) {
      (null, null) => 0,
      (null, _) => 1,
      (_, null) => -1,
      (final x?, final y?) => x.compareTo(y),
    },
  );
}

/// `List.sort` is not stable: ties keep the order they came in.
List<InboxEntry> _sorted(List<InboxEntry> entries, int Function(InboxEntry a, InboxEntry b) by) {
  final order = [...entries.indexed]
    ..sort(
      (a, b) => switch (by(a.$2, b.$2)) {
        0 => a.$1 - b.$1,
        final c => c,
      },
    );
  return [for (final (_, e) in order) e];
}

/// The addresses a row keeps one per line.
List<String> lines(String s) => [
  for (final l in s.split('\n'))
    if (l.isNotEmpty) l,
];

/// A stored body with its attachments.
MessageBody bodyOf(BodyRow b) => MessageBody(b.body, b.kind, attachments: b.attachments);

/// The address of an Account of this database; null once it is removed (ADR 0016), a sync in flight included.
Future<String?> addressOf(PostinoDatabase db, String accountId) async =>
    (await db.accountsDao.byPosition()).where((a) => a.id == accountId).firstOrNull?.address;
