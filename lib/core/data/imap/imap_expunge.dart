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

/// Best effort: the refusal to tell is the one of the deletion.
Future<void> _unmark(ImapClient c, MessageSequence uids) async {
  try {
    await c.uidMarkUndeleted(uids);
  } on ImapException {
    // Still marked: the next try finds and deletes them, as `searchAsked` and the reads see the marked ones.
  }
}
