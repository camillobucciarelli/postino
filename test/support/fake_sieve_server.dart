import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

/// A ManageSieve server on localhost that keeps its scripts in memory and answers as told. It has two ports: the one of
/// the service, in clear, and the one [upgrade] moves to instead of a real TLS handshake, so what was sent in clear and
/// what was not stay apart.
class FakeSieveServer._(final ServerSocket _outside, final ServerSocket _inside) {
  /// The scripts by name, and the name of the active one.
  final scripts = <String, Uint8List>{};
  String? active;

  /// The `SIEVE` and `SASL` capabilities, and the line that offers STARTTLS.
  String extensions = 'fileinto foreverypart include imap4flags mime';
  String logins = 'PLAIN';
  String startTls = '"STARTTLS"\r\n';

  /// What to answer, verbatim, to a command by name (`GREETING` is the first answer) instead of the right thing.
  final answers = <String, String>{};

  /// What to answer, verbatim, to a command by name once it is done: the right answer got lost.
  final lost = <String, String>{};

  /// Runs before each command inside the encryption: what another program does meanwhile.
  void Function(String name)? before;

  /// All that arrived in clear, and the commands inside the encryption (their literals as `{text}`), in order.
  final clear = StringBuffer();
  final commands = <String>[];

  /// The names of [commands].
  List<String> get names => [for (final c in commands) c.split(' ').first];

  int get port => _outside.port;

  static const host = '127.0.0.1';

  static Future<FakeSieveServer> start() async {
    final server = FakeSieveServer._(await ServerSocket.bind(host, 0), await ServerSocket.bind(host, 0));
    server._outside.listen((s) => server._serve(s, encrypted: false));
    server._inside.listen((s) => server._serve(s, encrypted: true));
    return server;
  }

  Future<RawSocket> upgrade(RawSocket socket, StreamSubscription<RawSocketEvent> events, String host) async {
    // Closes the socket too.
    await events.cancel();
    return RawSocket.connect(FakeSieveServer.host, _inside.port);
  }

  Future<void> stop() async {
    await _outside.close();
    await _inside.close();
  }

  String _capabilities({required bool encrypted}) =>
      '"IMPLEMENTATION" "fake"\r\n"SIEVE" "$extensions"\r\n"SASL" "${encrypted ? logins : ''}"\r\n'
      '${encrypted ? '' : startTls}"VERSION" "1.0"\r\nOK\r\n';

  Future<void> _serve(Socket client, {required bool encrypted}) async {
    unawaited(client.done.then<void>((_) {}, onError: (_) {}));
    client.write((encrypted ? null : answers['GREETING']) ?? _capabilities(encrypted: encrypted));
    var data = '';
    // latin1: one character a byte.
    await for (final chunk in client.map(latin1.decode).handleError((_) {})) {
      if (!encrypted) clear.write(chunk);
      data += chunk;
      while (true) {
        final literal = RegExp(r'^([^\r\n]*)\{(\d+)\+\}\r\n').firstMatch(data);
        final int end;
        final String shown;
        String? body;
        if (literal != null) {
          end = literal.end + int.parse(literal[2]!) + 2;
          if (data.length < end) break;
          body = data.substring(literal.end, end - 2);
          shown = '${literal[1]}{$body}';
        } else {
          final newline = data.indexOf('\r\n');
          if (newline < 0) break;
          end = newline + 2;
          shown = data.substring(0, newline);
        }
        data = data.substring(end);
        final name = shown.split(' ').first;
        if (encrypted) {
          before?.call(name);
          commands.add(shown);
        }
        final argument = RegExp('"((?:[^"\\\\]|\\\\.)*)"').firstMatch(shown)?[1];
        final told = answers[name];
        final done = told == null ? _answer(name, argument, body, encrypted: encrypted) : utf8.encode(told);
        client.add(switch (lost[name]) {
          final answer? when encrypted => utf8.encode(answer),
          _ => done,
        });
        if (name == 'LOGOUT') await client.close();
      }
    }
  }

  List<int> _answer(String name, String? argument, String? body, {required bool encrypted}) {
    switch (name) {
      case 'CAPABILITY':
        return ascii.encode(_capabilities(encrypted: encrypted));
      case 'LISTSCRIPTS':
        return utf8.encode(
          '${[for (final s in scripts.keys) '"$s"${s == active ? ' ACTIVE' : ''}\r\n'].join()}OK "Listed."\r\n',
        );
      case 'GETSCRIPT':
        final script = scripts[argument];
        if (script == null) return ascii.encode('NO (NONEXISTENT) "no"\r\n');
        return [...ascii.encode('{${script.length}}\r\n'), ...script, ...ascii.encode('\r\nOK\r\n')];
      case 'PUTSCRIPT':
        scripts[argument!] = latin1.encode(body!);
      case 'SETACTIVE':
        active = argument;
    }
    return ascii.encode('OK\r\n');
  }
}
