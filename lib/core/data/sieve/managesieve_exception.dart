/// What went wrong while talking to a ManageSieve server.
enum ManageSieveError() {
  /// No connection, or nothing that speaks ManageSieve at that address.
  unreachable,

  /// The connection dropped, hung, or the server asked to come back later.
  lost,

  /// The server broke the protocol, or sent more than Postino accepts.
  protocol,

  /// The server offers no encryption: the password is never sent to it.
  notEncrypted,

  /// Its certificate is not valid for the host.
  untrusted,

  /// It sends the client to another server (REFERRAL), which Postino never follows with the password.
  referred,

  /// It offers no login that Postino knows.
  noLogin,

  /// It refused the user name or the password.
  login,

  /// It answered NO to a command; the response code says why, if any.
  refused,
}

/// Thrown by the ManageSieve client. [code] is the response code without its details (`QUOTA`, `NONEXISTENT`). The
/// server's own text is never in it: it may quote a script.
class const ManageSieveException(final ManageSieveError error, [final String? code]) implements Exception {
  @override
  String toString() => 'ManageSieveException(${[error.name, ?code].join(', ')})';
}
