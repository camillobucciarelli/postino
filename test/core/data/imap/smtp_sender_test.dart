// SMTP submission (#166) against a recorded server: SIZE, Bcc, refusals, and the password never logged.
import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:postino/core/data/imap/imap_failure.dart';
import 'package:postino/core/data/imap/password_credentials.dart';
import 'package:postino/core/data/imap/smtp_sender.dart';
import 'package:postino/core/data/mime.dart';
import 'package:postino/core/domain/mail_servers.dart';
import 'package:postino/core/domain/message.dart';
import 'package:postino/core/domain/result.dart';

import '../../../support/fake_platform.dart';
import '../../../support/recorded_smtp_server.dart';

const _id = 'imap:ada@example.com';
const _user = 'ada@example.com';
// Not a real credential: the recorded server accepts anything.
const _password = 'recorded-app-password';

final _raw = renderMime(
  const OutgoingMessage(
    messageId: '<s1@example.com>',
    from: 'Ada <ada@example.com>',
    to: ['bruno@example.com'],
    cc: ['carla@example.com'],
    bcc: ['dario@example.com'],
    subject: 'Ciao',
    body: '<p>Ciao Bruno</p>',
  ),
  DateTime.utc(2026),
);

Matcher _fails<F>() => throwsA(isA<ImapFailed>().having((e) => e.failure, 'failure', isA<F>()));

void main() {
  late RecordedSmtpServer server;
  late SmtpSender sender;

  Future<void> start({List<String> ehlo = const ['AUTH PLAIN LOGIN'], String? Function(String)? answer}) async {
    server = await RecordedSmtpServer.start(ehlo: ehlo, answer: answer);
    addTearDown(server.stop);
    final keychain = FakeSecureStore();
    await server.remember(keychain, _id, password: _password);
    sender = SmtpSender(_id, _user, keychain, connect: plainSmtpConnector);
  }

  test('onAccepted runs after the message is accepted and before QUIT (#175)', () async {
    await start();
    List<String>? seen;
    await sender.send(_raw, onAccepted: () async => seen = List.of(server.commands));
    expect(seen!.map((c) => c.split(' ').first), contains('DATA'));
    expect(seen!.map((c) => c.split(' ').first), isNot(contains('QUIT')));
  });

  test('onAccepted does not run when the server refuses the message (#175)', () async {
    await start(answer: (c) => c.startsWith('RCPT') ? '550 no' : null);
    var ran = false;
    await expectLater(sender.send(_raw, onAccepted: () async => ran = true), _fails<RejectedFailure>());
    expect(ran, isFalse);
  });

  test('submits to To, Cc and Bcc, without the Bcc header, after AUTH', () async {
    await start();
    await sender.send(_raw);
    expect(server.commands.map((c) => c.split(' ').first), [
      'EHLO',
      'AUTH',
      'MAIL',
      'RCPT',
      'RCPT',
      'RCPT',
      'DATA',
      'QUIT',
    ]);
    expect(server.commands.where((c) => c.startsWith('RCPT')), [
      'RCPT TO:<bruno@example.com>',
      'RCPT TO:<carla@example.com>',
      'RCPT TO:<dario@example.com>',
    ]);
    expect(server.lines.where((l) => l.toLowerCase().startsWith('bcc:')), isEmpty);
    expect(server.lines, contains('Message-Id: <s1@example.com>'));
  });

  test('over the SIZE the server announces: SizeLimitFailure before AUTH and MAIL', () async {
    await start(ehlo: const ['SIZE 100', 'AUTH PLAIN LOGIN']);
    await expectLater(
      sender.send(_raw),
      throwsA(
        isA<ImapFailed>().having(
          (e) => e.failure,
          'failure',
          isA<SizeLimitFailure>().having((f) => f.limitBytes, 'limitBytes', 100),
        ),
      ),
    );
    expect(server.commands.map((c) => c.split(' ').first), ['EHLO']);
  });

  test('a recipient refused (5xx) is RejectedFailure; a 4xx is retried later', () async {
    await start(answer: (c) => c.startsWith('RCPT') ? '550 5.1.1 no such user' : null);
    await expectLater(sender.send(_raw), _fails<RejectedFailure>());
    await server.stop();
    await start(answer: (c) => c.startsWith('RCPT') ? '500 5.5.1 syntax' : null);
    await expectLater(sender.send(_raw), _fails<RejectedFailure>(), reason: '500 is the lowest permanent code');
    await server.stop();
    await start(answer: (c) => c.startsWith('MAIL') ? '451 4.3.0 try later' : null);
    await expectLater(sender.send(_raw), _fails<UnexpectedFailure>());
  });

  test('a refused AUTH is AuthFailure', () async {
    await start(answer: (c) => c.startsWith('AUTH') ? '535 5.7.8 bad credentials' : null);
    await expectLater(sender.send(_raw), _fails<AuthFailure>());
  });

  test('the password never reaches the log', () async {
    await start(answer: (c) => c.startsWith('RCPT TO:<dario') ? '550 5.1.1 no such user' : null);
    final printed = <String>[];
    final debug = debugPrint;
    debugPrint = (m, {wrapWidth}) => printed.add(m ?? '');
    try {
      await runZoned(() async {
        await expectLater(sender.send(_raw), _fails<RejectedFailure>());
      }, zoneSpecification: ZoneSpecification(print: (_, _, _, line) => printed.add(line)));
    } finally {
      debugPrint = debug;
    }
    // The password went to the server, inside AUTH PLAIN, and nowhere else.
    final plain = server.commands.singleWhere((c) => c.startsWith('AUTH PLAIN ')).substring(11);
    expect(utf8.decode(base64.decode(plain)), endsWith('\u0000$_password'));
    expect(printed.where((l) => l.contains(_password) || l.contains(plain)), isEmpty);
  });

  test('no password here: AuthFailure, and nothing is asked to the server', () async {
    await start();
    final empty = SmtpSender(_id, _user, FakeSecureStore(), connect: plainSmtpConnector);
    await expectLater(empty.send(_raw), _fails<AuthFailure>());
    expect(server.lines, isEmpty);
  });

  test('SIZE: a message as long as the limit goes, and 0 is no limit (RFC 1870)', () async {
    for (final size in [utf8.encode(withoutBcc(_raw)).length, 0]) {
      await start(ehlo: ['SIZE $size', 'AUTH PLAIN LOGIN']);
      await sender.send(_raw);
      expect(server.commands, contains('DATA'), reason: 'SIZE $size');
    }
  });

  group('connectSmtp', () {
    /// A sender that reaches the recorded server, which only speaks in clear, as its saved [security] says.
    Future<SmtpSender> saved(ServerSecurity security) async {
      await start(answer: (c) => c == 'STARTTLS' ? '502 5.5.1 no TLS here' : null);
      final keychain = FakeSecureStore();
      await server.remember(keychain, _id, password: _password);
      final port = (await PasswordCredentials.read(keychain, _id))!.servers.smtp.port;
      final s = MailServer(host: '127.0.0.1', port: port, security: security);
      await PasswordCredentials(
        password: _password,
        servers: ServerSettings(imap: s, smtp: s),
      ).write(keychain, _id);
      return SmtpSender(_id, _user, keychain);
    }

    test('STARTTLS refused: the password never goes, and it does not read as a wrong password', () async {
      final sender = await saved(ServerSecurity.starttls);
      await expectLater(sender.send(_raw), _fails<RejectedFailure>());
      expect(server.commands.map((c) => c.split(' ').first), ['EHLO']);
      expect(server.lines, ['EHLO localhost', 'STARTTLS']);
    });

    test('TLS: nothing goes in clear', () async {
      final sender = await saved(ServerSecurity.ssl);
      await expectLater(sender.send(_raw), _fails<OfflineFailure>());
      expect(server.commands, isEmpty);
    });
  });

  test('withoutBcc: lines folded with a tab, no text, no header, a first line folded', () {
    expect(withoutBcc('Bcc: b@example.com,\r\n\tc@example.com\r\nTo: d'), 'To: d');
    expect(withoutBcc('To: d,\r\n\te\r\nBcc: b'), 'To: d,\r\n\te');
    expect(withoutBcc('\r\n\r\nBcc: in the body'), '\r\n\r\nBcc: in the body');
    expect(withoutBcc(' folded, of no header\r\nTo: d'), ' folded, of no header\r\nTo: d');
  });

  test('withoutBcc drops the header and its folded lines only', () {
    expect(
      withoutBcc('From: a\r\nBcc: b@example.com,\r\n c@example.com\r\nTo: d\r\n\r\nBcc: in the body\r\n'),
      'From: a\r\nTo: d\r\n\r\nBcc: in the body\r\n',
    );
  });
}
