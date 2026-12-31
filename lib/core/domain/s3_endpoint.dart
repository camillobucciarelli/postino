/// The endpoint of an object storage as the user pastes it: Cloudflare shows it with the bucket at the end.
class const S3Endpoint(
  /// L'indirizzo del servizio, solo HTTPS e senza percorso.
  final Uri uri, {

  /// Il bucket scritto in fondo all'indirizzo, se c'è.
  final String? bucket,
}) {
  /// Crea l'endpoint.
  this;

  /// The endpoint in [text], `https://` when it names no scheme; null when it is not one, or is not HTTPS.
  static S3Endpoint? parse(String text) {
    final trimmed = text.trim();
    if (trimmed.isEmpty || trimmed.contains(RegExp(r'\s'))) return null;
    final uri = Uri.tryParse(trimmed.contains('://') ? trimmed : 'https://$trimmed');
    if (uri == null || !uri.isScheme('https') || uri.host.isEmpty) return null;
    if (uri.userInfo.isNotEmpty || uri.hasQuery || uri.hasFragment) return null;
    final path = uri.pathSegments.where((s) => s.isNotEmpty).toList();
    if (path.length > 1) return null;
    return S3Endpoint(Uri.parse('https://${uri.authority}'), bucket: path.firstOrNull);
  }

  /// Whether [text] asks for a connection in clear, which Postino never opens.
  static bool isInsecure(String text) => text.trim().toLowerCase().startsWith('http://');

  /// Whether [name] can be a bucket: letters, digits, dots, hyphens and underscores, from 3 to 63.
  static bool isBucketName(String name) => RegExp(r'^[A-Za-z0-9][A-Za-z0-9._-]{1,61}[A-Za-z0-9]$').hasMatch(name);
}
