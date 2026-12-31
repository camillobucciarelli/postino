import 'dart:convert';

import '../../domain/result.dart';
import '../../domain/settings_backend.dart';
import '../oauth/oauth_failed.dart';
import '../oauth/oauth_guard.dart';
import 'dropbox_http.dart';

/// The file of the Impostazioni di Postino in the app's folder in Dropbox (ADR 0026), over [DropboxHttp]. It moves
/// sealed text and never sees the key (ADR 0019). A write names the revision it read, and Dropbox refuses it when the
/// file changed since: `SettingsExchange` then reads, merges and writes again.
class DropboxSettingsBackend(final DropboxHttp _dropbox) implements SettingsBackend {
  /// The file, in the only folder the token opens.
  static const path = '/postino-settings.json';

  /// The revision the last read or write found; null when there was no file, or nothing was read yet: a write then only
  /// creates it.
  String? _rev;

  /// No Postino ever wrote it in clear here.
  @override
  bool get mayBePlain => false;

  @override
  Future<Result<List<String>>> read() => oauthGuard(() async {
    try {
      final r = await _dropbox.files('download', {'path': path});
      _rev = _revOf(r.headers['dropbox-api-result'] ?? (throw const FormatException('Dropbox: no metadata')));
      // The user can overwrite this file: bytes that are no text are a damaged file, not a failed read.
      return Ok([utf8.decode(r.bodyBytes, allowMalformed: true)]);
    } on OAuthFailed catch (e) {
      if (e.failure is! NotFoundFailure) rethrow;
      _rev = null;
      return const Ok([]);
    }
  });

  @override
  Future<Result<void>> write(String text) => oauthGuard(() async {
    final r = await _dropbox.files('upload', {
      'path': path,
      'mode': switch (_rev) {
        final rev? => {'.tag': 'update', 'update': rev},
        null => 'add',
      },
      // Never a copy under another name, and a file deleted since is a conflict too.
      'autorename': false,
      'strict_conflict': true,
      // No notification from the Dropbox app at every change of a setting.
      'mute': true,
    }, content: utf8.encode(text));
    _rev = _revOf(r.body);
    return const Ok(null);
  });

  /// One path, one file: two devices that create it at once conflict instead of doubling it.
  @override
  Future<Result<void>> dropDuplicates() async => const Ok(null);

  static String _revOf(String metadata) => (jsonDecode(metadata) as Map<String, dynamic>)['rev'] as String;
}
