import 'dart:convert';

import 'package:http/http.dart' as http;

import '../../domain/result.dart';
import '../json_objects.dart';
import 'graph_http.dart';

/// JSON batching: several requests in one call of Graph, each with an answer of its own.
class GraphBatch(final GraphHttp _graph) {
  /// The most requests Graph takes in one batch.
  static const max = 20;

  /// Sends a [method] with no body to each of [paths] (under `/me/`), at most [max]; the answers by path. A path with no
  /// answer is not there. A throttled batch is a [RateLimitFailure] at once, and it goes
  /// ahead of the requests waiting ([GraphHttp.send]).
  Future<Map<String, http.Response>> send(String method, List<String> paths) async {
    final r = await _graph.send(
      'POST',
      r'/v1.0/$batch',
      retryThrottled: false,
      first: true,
      body: {
        'requests': [
          for (final (i, path) in paths.indexed)
            {
              'id': '$i',
              'method': method,
              'url': '/me/$path',
              // The preferences of the batch itself do not reach its requests: without this one the ids are not immutable.
              'headers': {'Prefer': GraphHttp.prefer},
            },
        ],
      },
    );
    return {
      for (final a in jsonObjects(r['responses']))
        ?paths.elementAtOrNull(int.tryParse('${a['id']}') ?? paths.length): _answer(a),
    };
  }

  static http.Response _answer(Map<String, dynamic> a) => http.Response.bytes(
    utf8.encode(jsonEncode(a['body'] ?? const <String, dynamic>{})),
    a['status'] as int,
    headers: {
      for (final MapEntry(:key, :value) in (a['headers'] as Map<String, dynamic>? ?? const {}).entries)
        key.toLowerCase(): '$value',
    },
  );
}
