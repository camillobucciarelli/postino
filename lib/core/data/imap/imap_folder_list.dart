import 'package:enough_mail/enough_mail.dart' show ImapClient, Mailbox, ReturnOption;

import 'imap_session.dart';

/// Every folder, with `RETURN (SPECIAL-USE)` where announced: a plain LIST may leave the roles out (RFC 6154 §2).
/// [status]: with what tells whether it changed, where LIST-STATUS is announced. [session]: the one of [c], whose login
/// says what the server announces.
Future<List<Mailbox>> listFolders(ImapClient c, ImapSession session, {bool status = false}) {
  final options = [
    if (session.specialUse) ReturnOption.specialUse(),
    if (status) ReturnOption.status(['UIDNEXT', 'UIDVALIDITY', 'HIGHESTMODSEQ']),
  ];
  return c.listMailboxes(recursive: true, returnOptions: options.isEmpty ? null : options);
}
