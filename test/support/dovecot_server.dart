import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:postino/core/data/imap/password_credentials.dart';
import 'package:postino/core/domain/mail_servers.dart';
import 'package:postino/core/domain/platform_services.dart';

import 'test_certificate.dart';

const _dovecot = '/usr/sbin/dovecot';

/// Se impostata a `1` (da tool/ci/test.sh, in CI su Linux) un Dovecot mancante fa fallire i test invece di saltarli.
const requireDovecotEnv = 'POSTINO_REQUIRE_DOVECOT';

/// Perché i test con Dovecot vanno saltati, o null: servono i pacchetti apt dovecot-imapd, dovecot-lmtpd,
/// dovecot-managesieved e dovecot-sieve.
String? get dovecotSkipReason {
  if (Platform.environment[requireDovecotEnv] == '1') return null;
  const files = [_dovecot, '/usr/lib/dovecot/lmtp', '/usr/lib/dovecot/managesieve', '/usr/lib/dovecot/imap'];
  return Platform.isLinux && files.every((f) => File(f).existsSync())
      ? null
      : 'Dovecot con Pigeonhole non trovato (dovecot-imapd, -lmtpd, -managesieved, -sieve)';
}

/// Un Dovecot locale con Pigeonhole su porte libere: IMAP su TLS, ManageSieve con STARTTLS, e LMTP, da cui la posta
/// arriva passando per gli script Sieve come quella vera. Ogni utente nasce al primo accesso, con la password [password].
class DovecotServer._(
  final Process _process,
  final Directory _home,
  final int imapsPort,
  final int sievePort,
  final int _lmtpPort,
) {
  final password = _password;

  // Generata a ogni avvio: nessuna password nel sorgente.
  static final _password = [for (var i = 0; i < 20; i++) Random.secure().nextInt(36).toRadixString(36)].join();

  static const host = '127.0.0.1';

  /// Avvia il server; [extensions] sono quelle di Sieve da aggiungere (`+x`) o togliere (`-x`).
  static Future<DovecotServer> start({String extensions = ''}) async {
    final home = Directory.systemTemp.createTempSync('dove');
    if (testCertificate(home) == null) throw StateError('openssl non trovato');
    // Dovecot non consegna la posta a root: nei container si diventa nobody.
    final root = (Process.runSync('id', ['-u']).stdout as String).trim() == '0';
    final user = root ? 'nobody' : (Process.runSync('id', ['-un']).stdout as String).trim();
    String idOf(String flag) => (Process.runSync('id', [flag, user]).stdout as String).trim();
    final (uid, gid, group) = (idOf('-u'), idOf('-g'), idOf('-gn'));
    final ports = await _freePorts(3);
    File('${home.path}/dovecot.conf').writeAsStringSync('''
base_dir = ${home.path}/run
log_path = ${home.path}/log
protocols = imap lmtp sieve
listen = $host
ssl = yes
ssl_cert = <${home.path}/cert.pem
ssl_key = <${home.path}/key.pem
ssl_dh =
disable_plaintext_auth = yes
default_login_user = $user
default_internal_user = $user
default_internal_group = $group
mail_location = maildir:~/Maildir
first_valid_uid = 1
passdb {
  driver = static
  args = password=$_password
}
userdb {
  driver = static
  args = uid=$uid gid=$gid home=${home.path}/mail/%u
}
namespace inbox {
  inbox = yes
  separator = /
  mailbox Trash {
    auto = subscribe
    special_use = \\Trash
  }
}
service anvil {
  chroot =
}
service imap-login {
  chroot =
  inet_listener imap {
    port = 0
  }
  inet_listener imaps {
    port = ${ports[0]}
    ssl = yes
  }
}
service managesieve-login {
  chroot =
  inet_listener sieve {
    port = ${ports[1]}
  }
}
service lmtp {
  inet_listener lmtp {
    port = ${ports[2]}
  }
}
protocol lmtp {
  mail_plugins = sieve
  postmaster_address = postmaster@localhost
}
plugin {
  sieve = file:~/sieve;active=~/.dovecot.sieve
  ${extensions.isEmpty ? '' : 'sieve_extensions = $extensions'}
}
''');
    if (root) Process.runSync('chown', ['-R', '$uid:$gid', home.path]);
    final command = [_dovecot, '-F', '-c', '${home.path}/dovecot.conf'];
    final process = root
        ? await Process.start('setpriv', ['--reuid', uid, '--regid', gid, '--clear-groups', ...command])
        : await Process.start(command.first, command.sublist(1));
    final output = StringBuffer();
    process.stdout.transform(utf8.decoder).listen(output.write);
    process.stderr.transform(utf8.decoder).listen(output.write);
    final server = DovecotServer._(process, home, ports[0], ports[1], ports[2]);
    var exited = false;
    unawaited(process.exitCode.then((_) => exited = true));
    for (var i = 0; i < 100 && !exited; i++) {
      try {
        for (final p in ports) {
          (await Socket.connect(host, p)).destroy();
        }
        return server;
      } on SocketException {
        await Future<void>.delayed(const Duration(milliseconds: 100));
      }
    }
    final log = server.log;
    await server.stop();
    throw StateError('Dovecot non è partito:\n$output\n$log');
  }

  /// Il registro del server.
  String get log => switch (File('${_home.path}/log')) {
    final f when f.existsSync() => f.readAsStringSync(),
    _ => '',
  };

  /// Il registro con cui Pigeonhole dice gli errori degli script di [user] durante la consegna.
  String scriptErrorsOf(String user) => switch (File('${_home.path}/mail/$user/.dovecot.sieve.log')) {
    final f when f.existsSync() => f.readAsStringSync(),
    _ => '',
  };

  /// Scrive nel Portachiavi le credenziali dell'utente come le salva un Account.
  Future<void> remember(SecureStore keychain, String accountId, {String? password}) {
    final s = MailServer(host: host, port: imapsPort, security: ServerSecurity.ssl);
    return PasswordCredentials(
      password: password ?? this.password,
      servers: ServerSettings(imap: s, smtp: s),
    ).write(keychain, accountId);
  }

  /// Consegna [message] a [user] con LMTP.
  Future<void> deliver(String user, String message) async {
    final socket = await Socket.connect(host, _lmtpPort);
    try {
      final lines = StreamIterator(utf8.decoder.bind(socket).transform(const LineSplitter()));
      Future<void> expect(String code) async {
        do {
          if (!await lines.moveNext()) throw StateError('LMTP chiuso');
          if (!lines.current.startsWith(code)) throw StateError('LMTP: ${lines.current}');
        } while (lines.current.startsWith('$code-'));
      }

      await expect('220');
      for (final (command, code) in [
        ('LHLO prova', '250'),
        ('MAIL FROM:<prova@example.org>', '250'),
        ('RCPT TO:<$user>', '250'),
        ('DATA', '354'),
        ('${message.replaceAll(RegExp('\r?\n'), '\r\n').replaceAll('\r\n.', '\r\n..')}\r\n.', '250'),
      ]) {
        socket.write('$command\r\n');
        await expect(code);
      }
    } finally {
      socket.destroy();
    }
  }

  /// Ferma il server e cancella la sua posta.
  Future<void> stop() async {
    _process.kill();
    await _process.exitCode;
    _home.deleteSync(recursive: true);
  }

  /// Tenute aperte finché ci sono tutte: chiusa subito, la stessa porta potrebbe uscire due volte.
  static Future<List<int>> _freePorts(int count) async {
    final sockets = [for (var i = 0; i < count; i++) await ServerSocket.bind(host, 0)];
    final ports = [for (final s in sockets) s.port];
    for (final s in sockets) {
      await s.close();
    }
    return ports;
  }
}
