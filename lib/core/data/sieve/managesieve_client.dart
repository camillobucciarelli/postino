import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'managesieve_capabilities.dart';
import 'managesieve_exception.dart';
import 'managesieve_response.dart';
import 'managesieve_wire.dart';

/// A script on the server; at most one is active, the one that runs on the new mail.
typedef SieveScriptName = ({String name, bool active});

/// A small ManageSieve client (RFC 5804): one connection, one command at a time. It exists only once encrypted
/// (`open`), so the password cannot go out in clear. Throws only [ManageSieveException]; never logs.
class ManageSieveClient._(final ManageSieveWire _wire, final Duration _timeout) {
  /// The port of the service (IANA).
  static const defaultPort = 4190;

  /// The longest string sent quoted, in bytes (RFC 5804 4, `quoted`).
  static const _quotedLimit = 1024;

  /// What the server can do now: read again after the encryption and after the login.
  ManageSieveCapabilities get capabilities => _capabilities;
  var _capabilities = const ManageSieveCapabilities();

  /// Connects to [host], encrypts with STARTTLS and checks the certificate. [timeout] is for each answer.
  static Future<ManageSieveClient> open(
    String host,
    int port, {
    Duration timeout = const Duration(seconds: 15),
    bool Function(X509Certificate)? onBadCertificate,
    SieveUpgrade? upgrade,
  }) async {
    final ManageSieveClient client;
    try {
      client = ManageSieveClient._(ManageSieveWire(await RawSocket.connect(host, port, timeout: timeout)), timeout);
    } on SocketException {
      throw const ManageSieveException(ManageSieveError.unreachable);
    }
    try {
      try {
        await client._readCapabilities();
      } on ManageSieveException catch (e) {
        // Another service on that port, or one that says nothing: there is no ManageSieve here.
        const notSieve = {ManageSieveError.protocol, ManageSieveError.lost};
        // A BYE with its reason is a ManageSieve server that does not want to talk now.
        throw notSieve.contains(e.error) && e.code == null
            ? const ManageSieveException(ManageSieveError.unreachable)
            : e;
      }
      if (!client._capabilities.startTls) throw const ManageSieveException(ManageSieveError.notEncrypted);
      await client._encrypt(
        host,
        upgrade ??
            (s, events, host) =>
                RawSecureSocket.secure(s, subscription: events, host: host, onBadCertificate: onBadCertificate),
      );
      return client;
    } on Object {
      client.close();
      rethrow;
    }
  }

  Future<void> _encrypt(String host, SieveUpgrade upgrade) async {
    try {
      await _command('STARTTLS');
    } on ManageSieveException catch (e) {
      throw e.error == ManageSieveError.refused ? const ManageSieveException(ManageSieveError.notEncrypted) : e;
    }
    try {
      await _wire.encrypt(upgrade, host).timeout(_timeout);
    } on TlsException catch (e) {
      final refused = '${e.message} ${e.osError?.message}'.contains('CERTIFICATE_VERIFY_FAILED');
      throw ManageSieveException(refused ? ManageSieveError.untrusted : ManageSieveError.lost);
    } on IOException {
      throw const ManageSieveException(ManageSieveError.lost);
    } on TimeoutException {
      throw const ManageSieveException(ManageSieveError.lost);
    }
    // What was said before the encryption may come from anyone: the server says it again.
    await _readCapabilities();
  }

  /// Logs in with PLAIN, then reads the capabilities again: they may be those of the user.
  Future<void> authenticate(String user, String password) async {
    if (!_capabilities.logins.contains('PLAIN')) throw const ManageSieveException(ManageSieveError.noLogin);
    if (user.contains('\u0000') || password.contains('\u0000')) {
      throw const ManageSieveException(ManageSieveError.login);
    }
    final plain = base64.encode(utf8.encode('\u0000$user\u0000$password'));
    try {
      await _command('AUTHENTICATE', arguments: [ascii.encode('PLAIN'), ascii.encode(plain)]);
    } on ManageSieveException catch (e) {
      throw e.error == ManageSieveError.refused ? ManageSieveException(ManageSieveError.login, e.code) : e;
    }
    _wire.write(ascii.encode('CAPABILITY\r\n'));
    await _readCapabilities();
  }

  Future<List<SieveScriptName>> listScripts() async => _decoded(
    await _command('LISTSCRIPTS'),
    (r) => [
      for (final line in r.lines)
        if (line case [final SieveText name, ...final rest])
          (name: name.text, active: rest.any((t) => t is SieveAtom && t.name == 'ACTIVE')),
    ],
  );

  /// The script [name], byte for byte.
  Future<Uint8List> getScript(String name) async =>
      switch ((await _command('GETSCRIPT', arguments: [utf8.encode(name)])).lines) {
        [[SieveText(:final bytes), ...], ...] => bytes,
        _ => throw const ManageSieveException(ManageSieveError.protocol),
      };

  /// Asks the server whether [script] is valid, where it can answer; a refusal is thrown.
  Future<void> checkScript(Uint8List script) async {
    if (_capabilities.versioned) await _command('CHECKSCRIPT', arguments: [script], literal: true);
  }

  /// Writes [script] as [name], over the one there; the server keeps the old one if it refuses it.
  Future<void> putScript(String name, Uint8List script) =>
      _command('PUTSCRIPT', arguments: [utf8.encode(name), script], literal: true);

  /// Makes [name] the script that runs on the new mail, instead of any other.
  Future<void> setActive(String name) => _command('SETACTIVE', arguments: [utf8.encode(name)]);

  /// Says goodbye, best effort, and closes.
  Future<void> logout() async {
    try {
      await _command('LOGOUT').timeout(const Duration(seconds: 3));
    } on Object {
      // Everything was answered already: nothing to lose.
    } finally {
      close();
    }
  }

  void close() => _wire.close();

  /// Sends [name] with [arguments] and reads the answer; anything but OK is thrown. With [literal] the last argument is
  /// sent counted whatever its size.
  Future<ManageSieveResponse> _command(
    String name, {
    List<Uint8List> arguments = const [],
    bool literal = false,
  }) async {
    final out = BytesBuilder()..add(ascii.encode(name));
    for (final (i, a) in arguments.indexed) {
      out.addByte(0x20);
      if (literal && i == arguments.length - 1 || a.length > _quotedLimit || a.any((b) => b < 0x20 || b == 0x7f)) {
        out
          ..add(ascii.encode('{${a.length}+}\r\n'))
          ..add(a);
      } else {
        out.addByte(0x22);
        for (final b in a) {
          if (b == 0x22 || b == 0x5c) out.addByte(0x5c);
          out.addByte(b);
        }
        out.addByte(0x22);
      }
    }
    out.add(const [13, 10]);
    _wire.write(out.takeBytes());
    return _answer();
  }

  Future<void> _readCapabilities() async => _capabilities = _decoded(await _answer(), ManageSieveCapabilities.of);

  Future<ManageSieveResponse> _answer() async {
    final ManageSieveResponse response;
    try {
      response = await ManageSieveResponse.read(_wire).timeout(_timeout);
    } on TimeoutException {
      // What comes late would answer the next command.
      close();
      throw const ManageSieveException(ManageSieveError.lost);
    }
    final ManageSieveResponse(:status, :code) = response;
    if (code == 'REFERRAL' && status != ManageSieveStatus.ok) {
      throw ManageSieveException(ManageSieveError.referred, code);
    }
    return switch (status) {
      ManageSieveStatus.ok => response,
      ManageSieveStatus.bye => throw ManageSieveException(ManageSieveError.lost, code ?? 'BYE'),
      ManageSieveStatus.no when code == 'TRYLATER' => throw ManageSieveException(ManageSieveError.lost, code),
      ManageSieveStatus.no => throw ManageSieveException(ManageSieveError.refused, code),
    };
  }

  /// [read] on [response]: text that is not UTF-8 is a server that breaks the protocol. Its FormatException is not let
  /// out: it quotes the text.
  static T _decoded<T>(ManageSieveResponse response, T Function(ManageSieveResponse) read) {
    try {
      return read(response);
    } on FormatException {
      throw const ManageSieveException(ManageSieveError.protocol);
    }
  }
}
