// IMAP IDLE against a recorded server that stops answering: the change signal goes down within the timeout and the
// connection is closed, never left open towards the server (#395).
import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:postino/core/data/imap/imap_idle.dart';
import 'package:postino/core/domain/mail_provider.dart';

import '../../../support/recorded_imap_server.dart';

void main() {
  // enough_mail waits for LOGIN, SELECT and the go-ahead of IDLE with no timeout of its own, for the end of IDLE
  // after DONE 4 s. IDLE renewed only after 25 minutes: its go-ahead is what times out.
  for (final (silent, renew) in [
    ('LOGIN', null),
    ('SELECT', null),
    ('IDLE', null),
    ('DONE', const Duration(milliseconds: 100)),
  ]) {
    test('a server that never answers $silent: down within the timeout, the connection closed', () async {
      final server = await RecordedImapServer.start(
        (c) => switch (c.split(' ').first.toUpperCase()) {
          final verb when verb == silent => hang,
          'SELECT' => ['* 0 EXISTS', 'OK [READ-WRITE] SELECT completed'],
          // The go-ahead, then DONE is never answered.
          'IDLE' => ['+ idling'],
          _ => basics(c, capabilities: 'IMAP4rev1 IDLE') ?? ['OK'],
        },
      );
      addTearDown(server.stop);
      final signals = <ChangeSignal>[];
      final sub = imapIdle(
        host: '127.0.0.1',
        port: server.port,
        user: 'ada@example.com',
        password: () async => 'secret',
        connect: plainConnector,
        within: const Duration(milliseconds: 300),
        renew: renew ?? const Duration(minutes: 25),
      ).listen(signals.add);
      addTearDown(sub.cancel);

      final deadline = DateTime.now().add(const Duration(seconds: 3));
      Future<void> until(bool Function() done) async {
        while (!done()) {
          if (DateTime.now().isAfter(deadline)) {
            fail('still waiting on $silent: $signals, open ${server.open}, ${server.commands}');
          }
          await Future<void>.delayed(const Duration(milliseconds: 20));
        }
      }

      await until(() => signals.contains(ChangeSignal.down));
      // The client's close reaches the server.
      await until(() => server.open == 0);
    });
  }

  for (final oauth in [false, true]) {
    test(
      'credentials that never come (a keychain prompt unanswered, oauth: $oauth): down, the connection closed',
      () async {
        final server = await RecordedImapServer.start((c) => basics(c, capabilities: 'IMAP4rev1 IDLE') ?? ['OK']);
        addTearDown(server.stop);
        final never = Completer<String>().future;
        final signals = <ChangeSignal>[];
        final sub = imapIdle(
          host: '127.0.0.1',
          port: server.port,
          user: 'ada@example.com',
          password: oauth ? null : () => never,
          accessToken: oauth ? () => never : null,
          connect: plainConnector,
          within: const Duration(milliseconds: 300),
        ).listen(signals.add);
        addTearDown(sub.cancel);

        final deadline = DateTime.now().add(const Duration(seconds: 3));
        while (!signals.contains(ChangeSignal.down) || server.open > 0) {
          if (DateTime.now().isAfter(deadline)) fail('still waiting: $signals, open ${server.open}');
          await Future<void>.delayed(const Duration(milliseconds: 20));
        }
      },
    );
  }
}
