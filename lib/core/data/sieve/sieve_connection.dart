import 'dart:io' show X509Certificate;

import 'package:enough_mail/enough_mail.dart' show ImapClient;

import '../../domain/platform_services.dart';
import '../../domain/result.dart';
import '../../domain/rules/rules_server.dart';
import '../imap/imap_failure.dart';
import '../imap/imap_session.dart';
import '../imap/password_credentials.dart';
import 'managesieve_client.dart';
import 'managesieve_exception.dart';
import 'managesieve_wire.dart';

/// How the Regole reach the servers of an IMAP Account, ManageSieve and the mail, with the credentials of the mail. Each
/// call opens its own connection and closes it.
class SieveConnection(
  final String _accountId,

  /// The user name: the Account's address.
  final String _address,
  final SecureStore _keychain, {

  /// Where the service is, when the user gave it by hand; else the IMAP server, on the standard port.
  final Future<RulesServer?> Function()? _server,
  final ImapConnector _connect = connectImap,
  final bool Function(X509Certificate)? _onBadCertificate,
  final SieveUpgrade? _upgrade,
  final Duration _timeout = const Duration(seconds: 15),
}) {
  /// [body] on an IMAP connection of its own.
  Future<T> imap<T>(Future<T> Function(ImapClient c, ImapSession session) body) async {
    final session = ImapSession(
      _accountId,
      _address,
      _keychain,
      connect: _connect,
      onBadCertificate: _onBadCertificate,
    );
    try {
      return await session.run((c) => body(c, session), setup: _timeout);
    } finally {
      await session.close();
    }
  }

  /// [body] on a ManageSieve connection of its own, logged in.
  Future<Result<T>> sieve<T>(Future<T> Function(ManageSieveClient c) body) => imapGuard(() async {
    ManageSieveClient? client;
    try {
      final credentials = await _credentials();
      final server = await _server?.call();
      client = await ManageSieveClient.open(
        server?.host ?? credentials.servers.imap.host,
        server?.port ?? RulesServer.defaultPort,
        timeout: _timeout,
        onBadCertificate: _onBadCertificate,
        upgrade: _upgrade,
      );
      await client.authenticate(_address, credentials.password);
      return await body(client);
    } on ManageSieveException catch (e) {
      throw ImapFailed(await _failureOf(e));
    } finally {
      await client?.logout();
    }
  });

  Future<PasswordCredentials> _credentials() async {
    final PasswordCredentials? credentials;
    try {
      credentials = await PasswordCredentials.read(_keychain, _accountId);
    } on FormatException {
      // Dropped: it quotes what it could not read, and the page shows the reason of a failure.
      throw const ImapFailed(AuthFailure(reason: 'unreadable password'));
    }
    return credentials ?? (throw const ImapFailed(AuthFailure(reason: 'no password here')));
  }

  /// The Failure of [e]. A service that does not answer, or refuses the login, is judged by the mail: if that fails too,
  /// the failure is its own (no network, a changed password).
  Future<Failure> _failureOf(ManageSieveException e) async {
    Future<Failure> unlessMail(RulesServerProblem problem) async =>
        switch (await imapGuard(() => imap((_, _) async {}))) {
          Ok() => RulesServerFailure(problem),
          Err(:final failure) => failure,
        };
    return switch (e.error) {
      ManageSieveError.unreachable => await unlessMail(RulesServerProblem.missing),
      ManageSieveError.login || ManageSieveError.noLogin => await unlessMail(RulesServerProblem.login),
      ManageSieveError.notEncrypted => const RulesServerFailure(RulesServerProblem.notEncrypted),
      ManageSieveError.untrusted => const RulesServerFailure(RulesServerProblem.untrusted),
      ManageSieveError.referred => const RulesServerFailure(RulesServerProblem.referred),
      ManageSieveError.lost => const OfflineFailure(),
      ManageSieveError.refused => RejectedFailure(
        'the server refused the script${e.code == null ? '' : ': ${e.code}'}',
      ),
      ManageSieveError.protocol => UnexpectedFailure(e),
    };
  }
}
