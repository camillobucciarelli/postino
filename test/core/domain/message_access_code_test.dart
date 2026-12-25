// Which messages have a Codice di accesso (#466): where they are, who wrote them, and what is read of them.
import 'package:flutter_test/flutter_test.dart';
import 'package:postino/core/domain/message.dart';
import 'package:postino/core/domain/message_access_code.dart';

import '../../support/fake_mail_provider.dart';

void main() {
  const text = 'Il tuo codice di verifica è 482913';
  String? code(Message m, {MessageBody? body}) => accessCodeOf(m, self: 'me@example.com', body: body)?.value;

  test('in the subject or in the preview', () {
    expect(code(msg('1', snippet: text)), '482913');
    expect(code(msg('1', subject: text)), '482913');
    expect(code(msg('1')), isNull);
  });

  test('in the body, HTML or not, where the preview stops short', () {
    final m = msg('1', subject: 'Accesso', snippet: 'Ciao Ada, ecco');
    const html =
        '<style>.a{width:600000px}</style><p>Codice di verifica:</p><table><tr><td><b>482913</b></td></tr></table>';
    expect(code(m, body: const MessageBody(html, BodyKind.html)), '482913');
    expect(code(m, body: const MessageBody(text, BodyKind.testo)), '482913');
  });

  test('two codes in the body are no code, whatever the preview says', () {
    const body = MessageBody('Codice di verifica 482913. Codice di verifica 104882.', BodyKind.testo);
    expect(code(msg('1', snippet: text), body: body), isNull);
  });

  test('a preview cut in the middle of the code offers nothing', () {
    final long = 'Ciao Ada, qualcuno ha chiesto di entrare nel tuo account. '.padRight(90, 'x');
    expect(code(msg('1', snippet: '$long. Codice di verifica 4829')), isNull);
    expect(code(msg('1', snippet: '$long. Codice di verifica 4829 13')), isNull);
    expect(code(msg('1', snippet: '$long. Codice di verifica 482913. Scade tra')), '482913');
  });

  test('a row has the Etichette of its Conversazione: a reply of the user does not hide the code', () {
    final m = msg('1', snippet: text, labelIds: [inboxLabelId, sentLabelId]);
    String? row(List<String> own) => accessCodeOf(m, self: 'me@example.com', labelIds: own)?.value;
    expect(row([inboxLabelId]), '482913');
    expect(row([sentLabelId]), isNull, reason: 'the last message is the user’s, sent from an alias');
  });

  for (final label in [trashLabelId, spamLabelId, draftLabelId, sentLabelId]) {
    test('none in $label', () => expect(code(msg('1', snippet: text, labelIds: [label])), isNull));
  }

  test('none in what the user wrote', () => expect(code(msg('1', snippet: text, from: 'Me@example.com')), isNull));

  test('offered for one hour', () {
    final now = DateTime.utc(2026, 10, 28, 12);
    bool offered(Duration age) => offersAccessCode(msg('1', date: now.subtract(age)), now);
    expect(offered(const Duration(minutes: 59)), isTrue);
    expect(offered(const Duration(hours: 1)), isFalse);
    expect(offered(const Duration(minutes: -2)), isTrue, reason: 'a server whose clock is ahead');
  });
}
