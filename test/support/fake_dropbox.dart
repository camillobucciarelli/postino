import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

/// Dropbox's file API for one file in memory, as its documentation says it answers: a revision per write, and a
/// conflict for a write that does not name the current one. Share one between devices to sync them.
class FakeDropbox() {
  /// The file, and its revision; null while there is none.
  String? file;
  var _rev = 0;
  String get rev => _rev.toRadixString(16).padLeft(9, '0');

  /// Every request, the token ones too.
  final requests = <http.Request>[];

  /// The arguments of each upload.
  final uploads = <Map<String, dynamic>>[];

  /// Runs once before the next upload is judged: another device writing in between.
  Future<void> Function()? beforeUpload;

  /// While set, it answers in place of the file API.
  http.Response? answer;

  late final http.Client client = MockClient(_handle);

  /// Writes from outside: the user, or another program.
  void put(String? text) {
    file = text;
    _rev++;
  }

  /// A refusal as the API gives it, with [error] as its union.
  static http.Response refusal(Map<String, Object?> error, [int status = 409]) =>
      http.Response(jsonEncode({'error_summary': 'not to be parsed', 'error': error}), status);

  Future<http.Response> _handle(http.Request r) async {
    requests.add(r);
    if (answer case final a?) return a;
    final arg = jsonDecode(r.headers['dropbox-api-arg']!) as Map<String, dynamic>;
    if (r.url.path == '/2/files/download') {
      final text = file;
      if (text == null) {
        return refusal({
          '.tag': 'path',
          'path': {'.tag': 'not_found'},
        });
      }
      return http.Response.bytes(utf8.encode(text), 200, headers: {'dropbox-api-result': _metadata});
    }
    uploads.add(arg);
    final before = beforeUpload;
    beforeUpload = null;
    await before?.call();
    final current = switch (arg['mode']) {
      'add' => file == null,
      {'.tag': 'update', 'update': final String named} => file != null && named == rev,
      _ => throw StateError('mode ${arg['mode']}'),
    };
    if (!current) {
      return refusal({
        '.tag': 'path',
        'reason': {
          '.tag': 'conflict',
          'conflict': {'.tag': 'file'},
        },
      });
    }
    put(utf8.decode(r.bodyBytes));
    return http.Response(_metadata, 200);
  }

  String get _metadata => jsonEncode({'name': 'postino-settings.json', 'rev': rev});
}
