import 'dart:async';
import 'dart:io';

import 'package:enough_mail/enough_mail.dart';

import '../../domain/result.dart';

/// A [Failure] already mapped, thrown inside the IMAP adapter and turned into an [Err] by [imapGuard].
class const ImapFailed(final Failure failure) implements Exception {
  @override
  String toString() => 'ImapFailed($failure)';
}

/// Runs [body]: an [ImapFailed] is its failure, anything else thrown is unexpected.
Future<Result<T>> imapGuard<T>(Future<T> Function() body) async {
  try {
    return Ok(await body());
  } on ImapFailed catch (e) {
    return Err(e.failure);
  } on Object catch (e) {
    return Err(UnexpectedFailure(e));
  }
}

/// The Failure of [error], thrown [atLogin] or not, with the connection still up ([connected]) or not.
/// enough_mail reports a timeout and a lost connection with the same exception as a server's NO: only a protocol
/// error at the login on a live connection is a refusal of the credentials, unless the server says it is only
/// unavailable for now (RFC 5530 `[UNAVAILABLE]`) or has too many connections of this user (`[LIMIT]`, or in words).
/// Never carries the password: the login command is not part of any exception enough_mail throws.
Failure imapFailure(Object error, {required bool atLogin, required bool connected}) => switch (error) {
  ImapFailed(:final failure) => failure,
  SocketException() || TlsException() || TimeoutException() => const OfflineFailure(),
  ImapException(message: 'timeout') => const OfflineFailure(),
  ImapException() || SmtpException() when !connected => const OfflineFailure(),
  ImapException(:final message?) when atLogin && _notNow.hasMatch(message) => const OfflineFailure(),
  ImapException() || SmtpException() when atLogin => const AuthFailure(reason: 'login refused'),
  _ => UnexpectedFailure(error),
};

final _notNow = RegExp(r'UNAVAILABLE|\[LIMIT\]|(too many|maximum)\b.*\bconnections', caseSensitive: false);

/// What [e], the answer to [what], means: a connection lost is [e] itself; a refusal for now is [OfflineFailure], which
/// keeps an Azione queued; the rest (no such folder, BAD) is final, [RejectedFailure].
Exception imapRefusal(ImapClient c, ImapException e, String what) {
  if (!c.isConnected || e.message == 'timeout') return e;
  if (_temporary.hasMatch(e.message ?? '')) return const ImapFailed(OfflineFailure());
  return ImapFailed(RejectedFailure('the server refused $what'));
}

/// The response codes that say try again (RFC 5530): the server is unavailable, in trouble, or the mailbox in use.
final _temporary = RegExp(r'\[(UNAVAILABLE|SERVERBUG|INUSE|LIMIT)\]', caseSensitive: false);
