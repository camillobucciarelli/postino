import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:postino/core/data/sieve/managesieve_client.dart';
import 'package:postino/core/data/sieve/managesieve_exception.dart';
import 'package:postino/core/data/sieve/managesieve_wire.dart';

import '../../../support/fake_sieve_server.dart';
import '../../../support/test_certificate.dart';

const _password = 'pàss"wd';
final _plain = base64.encode(utf8.encode('\u0000ada@example.org\u0000$_password'));

void main() {
  late FakeSieveServer server;

  setUp(() async {
    server = await FakeSieveServer.start();
    addTearDown(server.stop);
  });

  Future<ManageSieveClient> login({Duration timeout = const Duration(seconds: 5), SieveUpgrade? upgrade}) async {
    final c = await ManageSieveClient.open(
      FakeSieveServer.host,
      server.port,
      timeout: timeout,
      upgrade: upgrade ?? server.upgrade,
    );
    addTearDown(c.close);
    await c.authenticate('ada@example.org', _password);
    return c;
  }

  Matcher fails(ManageSieveError error, [String? code]) => throwsA(
    isA<ManageSieveException>().having((e) => e.error, 'error', error).having((e) => e.code, 'code', code ?? anything),
  );

  void expectNoPassword() {
    expect(server.clear.toString(), isNot(contains('AUTHENTICATE')));
    expect(server.clear.toString(), isNot(contains(_plain)));
    expect(server.names, isNot(contains('AUTHENTICATE')));
  }

  group('the password', () {
    test('goes out only after the encryption', () async {
      await login();
      expect(server.clear.toString(), 'STARTTLS\r\n');
      expect(server.commands, ['AUTHENTICATE "PLAIN" "$_plain"', 'CAPABILITY']);
    });

    test('is not sent to a server without STARTTLS, even if it offers PLAIN in clear', () async {
      server.answers['GREETING'] = '"SIEVE" "fileinto"\r\n"SASL" "PLAIN"\r\nOK\r\n';
      await expectLater(login(), fails(ManageSieveError.notEncrypted));
      expect(server.clear.toString(), isEmpty);
    });

    test('is not sent when the server refuses STARTTLS', () async {
      server.answers['STARTTLS'] = 'NO "not now"\r\n';
      await expectLater(login(), fails(ManageSieveError.notEncrypted));
      expectNoPassword();
    });

    test('is not sent when answers were slipped in before the encryption', () async {
      server.answers['STARTTLS'] = 'OK\r\n"SIEVE" ""\r\n"SASL" "PLAIN"\r\nOK\r\n';
      await expectLater(login(), fails(ManageSieveError.protocol));
      expectNoPassword();
    });

    test('is not sent to a server whose certificate is not valid, and is to one trusted', () async {
      final directory = Directory.systemTemp.createTempSync('sieve');
      addTearDown(() => directory.deleteSync(recursive: true));
      final made = testCertificate(directory);
      if (made == null) return markTestSkipped('openssl non trovato');
      final context = SecurityContext()
        ..useCertificateChain(made.certificate)
        ..usePrivateKey(made.key);
      final received = StringBuffer();
      final tls = await ServerSocket.bind(FakeSieveServer.host, 0);
      addTearDown(tls.close);
      const capabilities = '"SIEVE" "fileinto"\r\n"SASL" "PLAIN"\r\n';
      tls.listen((s) {
        s.write('$capabilities"STARTTLS"\r\nOK\r\n');
        s.listen((bytes) async {
          received.write(latin1.decode(bytes));
          s.write('OK\r\n');
          await s.flush();
          try {
            // ignore: close_sinks, the client closes it.
            final secure = await SecureSocket.secureServer(s, context);
            secure
              ..write('${capabilities}OK\r\n')
              ..listen((bytes) {
                received.write(latin1.decode(bytes));
                secure.write('${capabilities}OK\r\n');
              }, onError: (_) {});
          } on IOException {
            // The client refused the certificate.
          }
        }, onError: (_) {});
      });
      await expectLater(ManageSieveClient.open(FakeSieveServer.host, tls.port), fails(ManageSieveError.untrusted));
      expect(received.toString(), 'STARTTLS\r\n');

      final c = await ManageSieveClient.open(FakeSieveServer.host, tls.port, onBadCertificate: (_) => true);
      addTearDown(c.close);
      await c.authenticate('ada@example.org', _password);
      expect(received.toString(), contains(_plain));
    });

    test('is not sent without PLAIN; refused, it is a login refused, with no secret in the error', () async {
      server.logins = 'GSSAPI';
      await expectLater(login(), fails(ManageSieveError.noLogin));
      expectNoPassword();
      server.logins = 'plain';
      server.answers['AUTHENTICATE'] = 'NO (AUTH-TOO-WEAK) {8}\r\n$_password\r\n';
      await expectLater(login(), fails(ManageSieveError.login, 'AUTH-TOO-WEAK'));
      await expectLater(login(), throwsA(predicate((e) => !'$e'.contains(_password))));
    });
  });

  test('a referral is never followed', () async {
    server.answers['AUTHENTICATE'] = 'BYE (REFERRAL "sieve://evil.example") {3}\r\nbye\r\n';
    await expectLater(login(), fails(ManageSieveError.referred));
    server.answers
      ..clear()
      ..['GREETING'] = 'BYE (REFERRAL sieve://evil.example) "go"\r\n';
    await expectLater(login(), fails(ManageSieveError.referred));
  });

  test('another service, a silent one, or nobody: there is no ManageSieve', () async {
    server.answers['GREETING'] = '* OK IMAP4rev1 ready\r\n';
    await expectLater(login(), fails(ManageSieveError.unreachable));
    server.answers['GREETING'] = '';
    await expectLater(login(timeout: const Duration(milliseconds: 200)), fails(ManageSieveError.unreachable));
    await server.stop();
    await expectLater(login(), fails(ManageSieveError.unreachable));
  });

  test('a server that is there and cannot talk now is not a missing one', () async {
    server.answers['GREETING'] = 'BYE (TRYLATER) "busy"\r\n';
    await expectLater(login(), fails(ManageSieveError.lost));
  });

  test('the capabilities are read again after the encryption and after the login', () async {
    server.answers['GREETING'] = '"sieve" "fileinto fake"\r\n"StartTls"\r\n{4}\r\nSASL ""\r\nok "hello"\r\n';
    final c = await login();
    expect(c.capabilities.extensions, {'fileinto', 'foreverypart', 'include', 'imap4flags', 'mime'});
    expect(c.capabilities.startTls, isFalse);
  });

  test('scripts are listed, whatever the form of their names', () async {
    final c = await login();
    server.answers['LISTSCRIPTS'] = '"a \\"b\\" \\\\"\r\n{7}\r\ncittà\n ACTIVE\r\n"ACTIVE"\r\nOk\r\n';
    expect(await c.listScripts(), [
      (name: r'a "b" \', active: false),
      (name: 'città\n', active: true),
      (name: 'ACTIVE', active: false),
    ]);
  });

  test('a script goes and comes back byte for byte, UTF-8 or not', () async {
    final c = await login();
    final script = Uint8List.fromList([...utf8.encode('# è "x" {3}\r\nOK\r\n'), 0xe8, 10, 13, 0x80]);
    await c.checkScript(script);
    await c.putScript('mio', script);
    await c.setActive('mio');
    expect(await c.getScript('mio'), script);
    expect(server.active, 'mio');
    expect(server.names.skip(2), ['CHECKSCRIPT', 'PUTSCRIPT', 'SETACTIVE', 'GETSCRIPT']);
  });

  test('CHECKSCRIPT is not asked to a server older than RFC 5804', () async {
    final c = await login();
    server.answers['CAPABILITY'] = '"SIEVE" "fileinto"\r\n"SASL" "PLAIN"\r\nOK\r\n';
    await c.authenticate('ada@example.org', _password);
    await c.checkScript(Uint8List(3));
    expect(server.names, isNot(contains('CHECKSCRIPT')));
  });

  test('NO carries its code without the details and never its text', () async {
    final c = await login();
    server.answers['PUTSCRIPT'] = 'NO (QUOTA/MAXSIZE) {12}\r\nline 1: "se"\r\n';
    await expectLater(c.putScript('a', Uint8List(1)), fails(ManageSieveError.refused, 'QUOTA'));
    server.answers['GETSCRIPT'] = 'NO "segreto"\r\n';
    await expectLater(c.getScript('a'), throwsA(predicate((e) => '$e' == 'ManageSieveException(refused)')));
  });

  test('a server that hangs, leaves or sends without end does not hold the client', () async {
    server.answers['LISTSCRIPTS'] = '"half';
    final c = await login();
    // Only this answer is waited for less: a slow machine still logs in.
    final soon = ZoneSpecification(
      createTimer: (_, parent, zone, _, f) => parent.createTimer(zone, const Duration(milliseconds: 100), f),
    );
    await expectLater(runZoned(c.listScripts, zoneSpecification: soon), fails(ManageSieveError.lost));
    server.answers['LISTSCRIPTS'] = 'BYE\r\n';
    await expectLater((await login()).listScripts(), fails(ManageSieveError.lost));
    server.answers['GETSCRIPT'] = '{4294967295}\r\n';
    await expectLater((await login()).getScript('a'), fails(ManageSieveError.protocol));
    server.answers['GETSCRIPT'] = 'x' * (ManageSieveWire.maxLine + 1);
    await expectLater((await login()).getScript('a'), fails(ManageSieveError.protocol));
    server.answers['GETSCRIPT'] = '"${'a' * 995}"\r\n' * (ManageSieveWire.maxResponse ~/ 999 + 1);
    await expectLater((await login()).getScript('a'), fails(ManageSieveError.protocol));
  });

  group('a server that says OK to STARTTLS and then nothing', () {
    const wait = Duration(seconds: 2);
    late int port;
    late Completer<void> closed;

    setUp(() async {
      closed = Completer();
      final silent = await ServerSocket.bind(FakeSieveServer.host, 0);
      addTearDown(silent.close);
      port = silent.port;
      silent.listen((s) {
        addTearDown(s.destroy);
        unawaited(s.done.then<void>((_) {}, onError: (_) {}));
        s.write('"SIEVE" ""\r\n"STARTTLS"\r\nOK\r\n');
        var told = false;
        s.listen(
          (_) {
            if (!told) s.write('OK\r\n');
            told = true;
          },
          onError: (_) {},
          onDone: closed.complete,
        );
      });
    });

    test('is left for good after the timeout', () async {
      await expectLater(
        ManageSieveClient.open(FakeSieveServer.host, port, timeout: wait),
        fails(ManageSieveError.lost),
      );
      await closed.future.timeout(const Duration(seconds: 10));
    });

    test('a handshake that ends too late leaves nothing open', () async {
      final given = Completer<void>();
      final left = Completer<void>();
      final inside = await ServerSocket.bind(FakeSieveServer.host, 0);
      addTearDown(inside.close);
      inside.listen((s) => s.listen((_) {}, onError: (_) {}, onDone: left.complete));
      await expectLater(
        ManageSieveClient.open(
          FakeSieveServer.host,
          port,
          timeout: wait,
          upgrade: (_, _, _) async {
            await given.future;
            return RawSocket.connect(FakeSieveServer.host, inside.port);
          },
        ),
        fails(ManageSieveError.lost),
      );
      given.complete();
      await left.future.timeout(const Duration(seconds: 10));
    });
  });
}
