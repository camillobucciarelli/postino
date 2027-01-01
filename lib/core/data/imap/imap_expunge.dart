import 'package:enough_mail/enough_mail.dart' show ImapClient, ImapException, MessageSequence;

import 'imap_asked.dart';
import 'imap_moves.dart' show expungeUid;

/// Deletes [uids] of the selected folder for good: `\Deleted`, then EXPUNGE. Refused, they are not left marked: the
/// sync would take them for gone and another client's EXPUNGE would delete them.
Future<void> expungeMarked(ImapClient c, MessageSequence uids, {required bool uidPlus}) =>
    imapAsked(c, 'the deletion', () async {
      try {
        await c.uidMarkDeleted(uids);
        await expungeUid(c, uids, uidPlus: uidPlus);
      } on ImapException {
        if (c.isConnected) await _unmark(c, uids);
        rethrow;
      }
    });

/// Takes `\Deleted` away from every message of the selected folder that has it, before a deletion without UIDPLUS: its
/// EXPUNGE takes them all, also one left marked by another client that waits for an Azione or came later.
// ponytail: one marked between this and the EXPUNGE, an instant, goes too; only UIDPLUS closes it.
Future<void> unmarkAll(ImapClient c) async {
  final marked = await searchAsked(c, 'DELETED');
  if (marked.isEmpty) return;
  await imapAsked(
    c,
    'the change of a flag',
    () => c.uidMarkUndeleted(MessageSequence.fromIds(marked..sort(), isUid: true)),
  );
}

/// Best effort: the refusal to tell is the one of the deletion.
Future<void> _unmark(ImapClient c, MessageSequence uids) async {
  try {
    await c.uidMarkUndeleted(uids);
  } on ImapException {
    // Still marked: the next try finds and deletes them, as `searchAsked` and the reads see the marked ones.
  }
}
