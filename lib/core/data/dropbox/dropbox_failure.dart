import 'dart:convert';

import 'package:http/http.dart' as http;

import '../../domain/result.dart';

/// Why Dropbox refused a call: the HTTP status, and for a 409 the tags of its error union, told apart by name and never
/// by position (an upload nests them deeper than a download).
Failure dropboxFailure(http.Response r) {
  final tags = _tags(r.body);
  final what = ['Dropbox: HTTP ${r.statusCode}', ...tags].join(' ');
  return switch (r.statusCode) {
    429 => const RateLimitFailure(),
    409 when tags.contains('too_many_write_operations') => const RateLimitFailure(),
    // Still refused with a token just refreshed: revoked, or without a permission.
    401 => AuthFailure(reason: what),
    409 when tags.contains('conflict') => const SettingsConflictFailure(),
    409 when tags.contains('not_found') => const NotFoundFailure(),
    409 when tags.contains('insufficient_space') => const SpaceFullFailure(),
    // Dropbox's own trouble: tried again by the next cycle.
    >= 500 => OfflineFailure(detail: what),
    _ => UnexpectedFailure(what),
  };
}

/// Every `.tag` in the `error` of [body], outermost first: names of Dropbox's API, never the user's data.
List<String> _tags(String body) {
  Iterable<String> tagsOf(Object? node) sync* {
    if (node is! Map<String, dynamic>) return;
    if (node['.tag'] case final String tag) yield tag;
    for (final child in node.values) {
      yield* tagsOf(child);
    }
  }

  try {
    if (jsonDecode(body) case {'error': final Object error}) return tagsOf(error).toList();
  } on FormatException catch (_) {}
  return const [];
}
