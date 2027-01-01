import 'package:drift/drift.dart';

import '../../domain/mail_action.dart';
import '../../domain/message.dart';
import '../postino_database.dart';
import 'messages_dao.dart';

/// Which messages a view shows: the one rule behind the lists, the unread, the reading view and its read marking.
extension MessagesDaoVisibility on MessagesDao {
  /// Whether the view [view] shows the message [t]. Cestino and Spam are views of their own (see the glossary): a
  /// message there keeps its other labels (Gmail, or the local Elimina until the Provider moves it) but shows in no
  /// other view, nor in its Conversazione opened from one. With both, the Cestino wins: Elimina from Spam adds TRASH
  /// here before the Provider takes SPAM away. Any other message shows, whatever its labels (a reply in Inviati too).
  /// No view shows one eliminato definitivamente ([notDeletedSql]).
  Expression<bool> inView($MessagesTable t, Expression<String> view) {
    final x = alias(messageLabels, 'x');
    return notExistsQuery(
          select(x)..where(
            (x) =>
                x.accountId.equalsExp(t.accountId) &
                x.messageId.equalsExp(t.id) &
                (x.labelId.equals(trashLabelId) & view.equals(trashLabelId).not() |
                    x.labelId.equals(spamLabelId) & view.isIn(const [spamLabelId, trashLabelId]).not()),
          ),
        ) &
        CustomExpression<bool>(notDeletedSql(t.aliasedName), watchedTables: [intents]);
  }
}

/// SQL: no voce of Elimina definitivamente (#378) waits on the message of the table or alias [row]. A sync may have
/// removed the message from under its voce and brought it back with another id (a move on IMAP): in the Cestino, the
/// one with the same Message-ID is that message.
String notDeletedSql(String row) =>
    "NOT EXISTS (SELECT 1 FROM intents dv WHERE dv.account_id = $row.account_id AND dv.attribute = '$placementAttribute' "
    "AND dv.wanted = '${Placement.deleted.name}' AND (dv.message_id = $row.id OR (dv.rfc_message_id = $row.message_id "
    "AND dv.rfc_message_id <> '' AND NOT EXISTS (SELECT 1 FROM messages dm WHERE dm.account_id = dv.account_id "
    'AND dm.id = dv.message_id) AND EXISTS (SELECT 1 FROM message_labels dl WHERE dl.account_id = $row.account_id '
    "AND dl.message_id = $row.id AND dl.label_id = '$trashLabelId'))))";
