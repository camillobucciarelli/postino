import 'managesieve_exception.dart';
import 'managesieve_response.dart';

/// What a ManageSieve server says it can do (RFC 5804 1.7).
class const ManageSieveCapabilities({
  final bool startTls = false,

  /// The logins it takes now, in upper case: often none before the encryption.
  final Set<String> logins = const {},

  /// The Sieve extensions its scripts may use.
  final Set<String> extensions = const {},

  /// Whether it follows RFC 5804: an older one has no CHECKSCRIPT.
  final bool versioned = false,
}) {
  /// Reads [response], the greeting or the answer to CAPABILITY. One without `SIEVE` is no ManageSieve server.
  factory of(ManageSieveResponse response) {
    final values = <String, String>{
      for (final line in response.lines)
        if (line case [final SieveText name, ...final rest])
          name.text.toUpperCase(): switch (rest) {
            [final SieveText value, ...] => value.text,
            _ => '',
          },
    };
    Set<String> words(String name) => {
      for (final w in (values[name] ?? '').split(' '))
        if (w.isNotEmpty) w,
    };
    if (!values.containsKey('SIEVE')) throw const ManageSieveException(ManageSieveError.protocol);
    return ManageSieveCapabilities(
      startTls: values.containsKey('STARTTLS'),
      logins: {for (final w in words('SASL')) w.toUpperCase()},
      extensions: words('SIEVE'),
      versioned: values.containsKey('VERSION'),
    );
  }
}
