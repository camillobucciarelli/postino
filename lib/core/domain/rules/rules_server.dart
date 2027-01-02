import 'package:equatable/equatable.dart';

/// Where the service for the Regole of an IMAP Account is, when the user gives it by hand (Sieve, ADR 0010). The
/// connection is always encrypted, so there is nothing else to choose.
class const RulesServer({
  /// Nome dell'host, per esempio `sieve.example.org`.
  required final String host,

  /// Porta TCP.
  required final int port,
}) extends Equatable {
  /// Crea il server.
  this;

  /// The port of the service (IANA).
  static const defaultPort = 4190;

  @override
  List<Object?> get props => [host, port];
}
