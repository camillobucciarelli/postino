import '../../domain/result.dart';
import '../oauth/oauth_failed.dart';
import 'graph_failure.dart';
import 'graph_http.dart';

/// The Stella of the Regole of Outlook (#445): its rules have no action for the flag, so they give the message
/// [category], and the first Postino that syncs puts the flag on and takes the category off, in one write. Without the
/// category a message is never starred again, so a Stella taken off stays off, on every device.
class GraphRuleStars(final GraphHttp _graph) {
  static const category = 'Postino: Stella';

  /// How many one sync writes: after days off, the mail does not wait for all of them. The others keep the category,
  /// and the next sync takes them.
  static const _atOnce = 40;

  /// Turns the category into the flag, in every folder: a Regola may have moved the message too.
  // ponytail: one GET at each sync, Regole or not; ask only the Accounts that have one if the polls get slow.
  Future<void> apply() async {
    final marked = await _graph.list(
      'messages',
      query: {r'$filter': "categories/any(c:c eq '$category')", r'$select': 'id,categories'},
    );
    await Future.wait(marked.take(_atOnce).map(_star));
  }

  Future<void> _star(Map<String, dynamic> message) async {
    final etag = message['@odata.etag'] as String?;
    try {
      await _graph.send(
        'PATCH',
        'messages/${message['id']}',
        body: {
          'flag': {'flagStatus': 'flagged'},
          'categories': [
            for (final c in message['categories'] as List<dynamic>? ?? const [])
              if (c != category) c,
          ],
        },
        headers: {'If-Match': ?etag},
      );
    } on OAuthFailed catch (e) {
      // Gone, or changed meanwhile (by another device that does the same): the next sync looks again.
      if (e.failure case NotFoundFailure() || RejectedFailure(reason: graphPreconditionFailed)) return;
      rethrow;
    }
  }
}
