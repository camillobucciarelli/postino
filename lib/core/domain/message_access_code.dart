import 'access_code.dart';
import 'find_access_code.dart';
import 'html_text.dart';
import 'message.dart';

/// The Codice di accesso of [message], if it has one (#466): in its subject and preview, or, with [body], in its text.
/// Never of a message in the Cestino or in Spam, of a Bozza, nor of one the user wrote ([self], the Account's address).
AccessCode? accessCodeOf(Message message, {required String self, MessageBody? body}) {
  if (message.labelIds.any(_excluded.contains) || message.from.toLowerCase() == self.toLowerCase()) return null;
  final inBody = body == null ? null : findAccessCode('${message.subject}\n${_text(body)}');
  return inBody ?? findAccessCode('${message.subject}\n${message.snippet}');
}

/// Whether the list and a notification still offer the code of [message] at [now]: it is old within the hour.
bool offersAccessCode(Message message, DateTime now) => now.difference(message.date) < AccessCode.offeredFor;

const _excluded = {trashLabelId, spamLabelId, draftLabelId, sentLabelId};

/// Its first part: a code is at the top, and a newsletter may be very long.
String _text(MessageBody body) {
  final text = body.kind == BodyKind.html ? htmlText(body.content) : body.content;
  return text.length > _read ? text.substring(0, _read) : text;
}

const _read = 10000;
