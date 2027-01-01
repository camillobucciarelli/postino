import '../../domain/result.dart';
import '../oauth/oauth_failed.dart';
import 'graph_http.dart';

/// The deletion for good on Graph: a Bozza replaced or removed (#183), a message of the Cestino (#378).
class GraphPurge(final GraphHttp _graph) {
  /// `permanentDelete` of message [id]; where Graph does not offer it (404, 405, 501) the ordinary DELETE: into Posta
  /// eliminata, or out of it into the recoverable items, where a copy is kept rather than lost. A message gone is
  /// [NotFoundFailure]. [retryThrottled] as in [GraphHttp.send].
  Future<void> call(String id, {bool retryThrottled = true}) async {
    try {
      await _graph.send('POST', 'messages/$id/permanentDelete', retryThrottled: retryThrottled);
    } on OAuthFailed catch (e) {
      final f = e.failure;
      final missing = f is NotFoundFailure || (f is UnexpectedFailure && RegExp('HTTP (405|501)').hasMatch('$f'));
      if (!missing) rethrow;
      await _graph.send('DELETE', 'messages/$id', retryThrottled: retryThrottled);
    }
  }
}
