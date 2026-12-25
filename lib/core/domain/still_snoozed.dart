import 'inbox_repository.dart';
import 'mail_action.dart';
import 'message.dart';

/// Whether the Conversazione still waits in Posticipati for the momento of [snooze] (#443): asked before its older
/// messages, just downloaded, follow the others. A reply may have brought it back meanwhile; another momento chosen
/// since, here or on another device, wins, and who chose it reaches them.
Future<bool> stillSnoozed(InboxRepository inbox, String accountId, String conversationId, Snooze snooze) async {
  // By Conversazione, not by message: on IMAP their ids change as they move.
  for (final row in await inbox.watchMessages(accountId, snoozedLabelId).first) {
    if (row.message.conversationId != conversationId) continue;
    // The momento is kept in milliseconds.
    return row.snoozed?.until.millisecondsSinceEpoch == snooze.until?.millisecondsSinceEpoch;
  }
  return false;
}
