// Addresses of the From, To and Cc headers (#47): display names, quoted and RFC 2047 encoded.

import 'package:flutter_test/flutter_test.dart';
import 'package:postino/core/domain/mailbox.dart';

void main() {
  test('a name and an address', () {
    expect(parseMailbox('Ada Okafor <ada@example.com>'), (name: 'Ada Okafor', address: 'ada@example.com'));
  });

  test('a bare address, or one in angle brackets, has no name', () {
    expect(parseMailbox(' ada@example.com '), (name: null, address: 'ada@example.com'));
    expect(parseMailbox('<ada@example.com>'), (name: null, address: 'ada@example.com'));
  });

  test('empty quotes are no name', () {
    expect(parseMailbox('"" <ada@example.com>'), (name: null, address: 'ada@example.com'));
  });

  test('a name folded on two lines still has its address', () {
    final m = parseMailbox('Ada\r\n Okafor <ada@example.com>');
    expect(m.address, 'ada@example.com');
    expect(m.name?.split(RegExp(r'\s+')), ['Ada', 'Okafor']);
  });

  test('a quoted name loses its quotes and escapes', () {
    expect(parseMailbox(r'"Okafor, Ada \"Lex\"" <ada@example.com>').name, 'Okafor, Ada "Lex"');
  });

  test('RFC 2047 names: Base64 and Q, UTF-8 and Latin-1, adjacent words joined', () {
    expect(parseMailbox('=?UTF-8?B?QWRhIFJvc3NpIOKAkyBTdHVkaW8=?= <ada@x.it>').name, 'Ada Rossi – Studio');
    expect(parseMailbox('=?ISO-8859-1?Q?Nicol=F2_Neri?= <n@x.it>').name, 'Nicolò Neri');
    expect(parseMailbox('"=?utf-8?q?Caf=C3=A9?= =?utf-8?q?_Bar?=" <c@x.it>').name, 'Café Bar');
    expect(decodeWords('=?UTF-8?B?not base64!?='), '=?UTF-8?B?not base64!?=');
  });

  test('an encoded word with broken bytes or a cut escape shows what it can', () {
    expect(decodeWords('=?UTF-8?Q?Caf=E9?='), 'Caf\uFFFD', reason: 'Latin-1 declared as UTF-8');
    expect(decodeWords('=?UTF-8?Q?Ada=?='), 'Ada=');
    expect(decodeWords('=?UTF-8?Q?Ada=4?='), 'Ada=4');
  });

  test('a list splits on commas outside quotes and angle brackets', () {
    expect(parseMailboxes('"Rossi, Carla" <carla@x.it>, bruno@x.it,, <"strano,"@x.it>'), [
      (name: 'Rossi, Carla', address: 'carla@x.it'),
      (name: null, address: 'bruno@x.it'),
      (name: null, address: '"strano,"@x.it'),
    ]);
  });

  test('a backslash escapes one character of a quoted name, and the list goes on after it', () {
    expect(parseMailboxes(r'"Ada \"Ace\" Okafor" <a@x.it>, "Rossi, Carla" <c@x.it>, b@x.it'), [
      (name: 'Ada "Ace" Okafor', address: 'a@x.it'),
      (name: 'Rossi, Carla', address: 'c@x.it'),
      (name: null, address: 'b@x.it'),
    ]);
  });

  test('a list splits from its first comma, and not on one after an escaped quote', () {
    expect(parseMailboxes('a@x.it, b@x.it').map((m) => m.address), ['a@x.it', 'b@x.it']);
    expect(parseMailboxes(r'"Schermo 15\", Carla" <c@x.it>, b@x.it'), [
      (name: 'Schermo 15", Carla', address: 'c@x.it'),
      (name: null, address: 'b@x.it'),
    ]);
  });

  test('the commas of a route inside the angle brackets do not split the list (RFC 5322, 4.4)', () {
    expect(parseMailboxes('Ada <@a.example,@b.example:ada@x.it>, b@x.it'), [
      (name: 'Ada', address: '@a.example,@b.example:ada@x.it'),
      (name: null, address: 'b@x.it'),
    ]);
  });

  test('formatMailbox writes the name before the address, if any', () {
    expect(formatMailbox((name: 'Ada', address: 'a@x.it')), 'Ada <a@x.it>');
    expect(formatMailbox((name: null, address: 'a@x.it')), 'a@x.it');
  });

  test('a name with specials is quoted and survives the round trip', () {
    for (final name in ['Rossi, Carla', 'Ada "Ace" Okafor', r'Back\slash', 'A <b>']) {
      final m = (name: name, address: 'a@x.it');
      expect(parseMailboxes(formatMailbox(m)), [m], reason: name);
    }
    expect(formatMailbox((name: 'Rossi, Carla', address: 'c@x.it')), '"Rossi, Carla" <c@x.it>');
  });

  test('the addresses of a header without comments, groups and names', () {
    for (final MapEntry(key: header, value: addresses) in const {
      '': <String>[],
      'ada@x.it (Ada)': ['ada@x.it'],
      r'(a (b\) c) d) Ada <ada@x.it (casa)> (ufficio)': ['ada@x.it'],
      'Ada <ada@x.it>, "Rossi, Bea; (B)" <bea@x.it>,, c@x.it': ['ada@x.it', 'bea@x.it', 'c@x.it'],
      'amici: Ada <ada@x.it>, bea@x.it;, c@x.it': ['ada@x.it', 'bea@x.it', 'c@x.it'],
      'undisclosed-recipients:;': <String>[],
      r'"dice \"a@b.it\"" <ada@x.it>': ['ada@x.it'],
      '<@uno.it,@due.it:ada@x.it>': ['@uno.it,@due.it:ada@x.it'],
      'ada@x.it (aperto': ['ada@x.it'],
    }.entries) {
      expect(headerAddresses(header), addresses, reason: header);
    }
  });
}
