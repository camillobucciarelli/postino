import 'access_code.dart';
import 'find_access_code.dart';
import 'html_text.dart';
import 'message.dart';

/// The Codice di accesso of [message], if it has one (#466): in its subject and preview, or, with [body], in its text
/// instead, which knows more: two codes there are no code. Never of a message in the Cestino or in Spam, of a Bozza,
/// nor of one the user wrote ([self], the Account's address). [row]: [message] is a row of the list, with the
/// Etichette of its whole Conversazione, where a reply of the user's says nothing of the last message.
AccessCode? accessCodeOf(Message message, {required String self, MessageBody? body, bool row = false}) {
  if (message.labelIds.any(_excluded.contains) || message.from.toLowerCase() == self.toLowerCase()) return null;
  if (!row && message.labelIds.any(_written.contains)) return null;
  return findAccessCode('${message.subject}\n${body == null ? _whole(message.snippet) : _text(body)}');
}

/// Whether the list and a notification still offer the code of [message] at [now]: it is old within the hour.
bool offersAccessCode(Message message, DateTime now) => now.difference(message.date) < AccessCode.offeredFor;

const _excluded = {trashLabelId, spamLabelId};
const _written = {draftLabelId, sentLabelId};

/// A long preview without its last word, or its last run of digits: it may be cut there, in the middle of the code.
String _whole(String snippet) => snippet.length < 90 ? snippet : snippet.replaceFirst(_last, '');
final _last = RegExp(r'(?:[\d\s-]+|\S+)$');

/// Its first part: a code is at the top, and a newsletter may be very long.
String _text(MessageBody body) {
  final text = body.kind == BodyKind.html ? htmlText(body.content) : body.content;
  return text.length > _read ? text.substring(0, _read) : text;
}

const _read = 10000;
