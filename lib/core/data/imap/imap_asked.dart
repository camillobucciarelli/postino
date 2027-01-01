import 'package:enough_mail/enough_mail.dart' show ImapClient, ImapException, Mailbox;

import 'imap_failure.dart';
import 'imap_folders.dart';
import 'imap_session.dart';

/// Asks the server [ask], [what] in words; a refusal is a failure ([imapRefusal]): where mail is deleted for good, an
/// answer not given never reads as «nothing there».
Future<T> imapAsked<T>(ImapClient c, String what, Future<T> Function() ask) async {
  try {
    return await ask();
  } on ImapException catch (e) {
    throw imapRefusal(c, e, what);
  }
}

/// Selects [folder], asked as [imapAsked].
Future<Mailbox> selectAsked(ImapClient c, ImapFolder folder, {required bool condstore}) =>
    imapAsked(c, 'to open ${folder.path}', () => c.selectMailboxByPath(folder.path, enableCondStore: condstore));

/// The UIDs of the selected folder matching [criteria], those marked `\Deleted` too: an earlier try that stopped
/// before the EXPUNGE left the message so.
Future<List<int>> searchAsked(ImapClient c, String criteria) => imapAsked(c, 'the search', () async {
  final r = await c.uidSearchMessages(searchCriteria: criteria, responseTimeout: ImapSession.timeout);
  final found = r.matchingSequence;
  return found == null || found.isEmpty ? const [] : found.toList();
});
