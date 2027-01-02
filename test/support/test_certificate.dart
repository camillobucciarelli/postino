import 'dart:io';

/// Un certificato autofirmato per 127.0.0.1 e la sua chiave, creati in [directory] con openssl: nessuna chiave nel
/// repository. Null se openssl non c'è.
({String certificate, String key})? testCertificate(Directory directory) {
  final made = (certificate: '${directory.path}/cert.pem', key: '${directory.path}/key.pem');
  try {
    final r = Process.runSync('openssl', [
      ...['req', '-x509', '-newkey', 'rsa:2048', '-nodes', '-days', '2', '-subj', '/CN=127.0.0.1'],
      ...['-addext', 'subjectAltName=IP:127.0.0.1', '-keyout', made.key, '-out', made.certificate],
    ]);
    return r.exitCode == 0 ? made : null;
  } on ProcessException {
    return null;
  }
}
