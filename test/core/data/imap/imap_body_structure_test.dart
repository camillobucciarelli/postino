import 'package:enough_mail/enough_mail.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:postino/core/data/imap/imap_body_structure.dart';

void main() {
  /// A part as a BODYSTRUCTURE gives it: the parameters named as in the message.
  BodyPart part({Map<String, String> disposition = const {}, Map<String, String> type = const {}}) {
    final d = ContentDispositionHeader('inline');
    final t = ContentTypeHeader('application/pdf');
    disposition.forEach(d.setParameter);
    type.forEach(t.setParameter);
    return BodyPart()
      ..size = 10
      ..contentDisposition = d
      ..contentType = t;
  }

  String nameOf(BodyPart p) => imapAttachments(structureParts(p)).map((a) => a.name).join('|');

  test('a name written as RFC 2231 says is a name, whole or in pieces', () {
    expect(nameOf(part(disposition: {'filename*': "UTF-8''citt%C3%A0.pdf"})), 'città.pdf');
    expect(nameOf(part(disposition: {'filename*0*': "UTF-8''citt%C3%A0", 'filename*1': '.pdf'})), 'città.pdf');
    expect(nameOf(part(type: {'name*': "UTF-8''citt%C3%A0.pdf"})), 'città.pdf');
    expect(nameOf(part(disposition: {'filename': 'a.pdf', 'filename*': "UTF-8''b.pdf"})), 'a.pdf');
    expect(nameOf(part()), '');
  });
}
