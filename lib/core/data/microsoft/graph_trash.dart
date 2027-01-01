import '../../domain/result.dart';
import '../../domain/trash_purge.dart';
import '../json_objects.dart';
import '../oauth/oauth_failed.dart';
import '../oauth/oauth_guard.dart';
import 'graph_batch.dart';
import 'graph_http.dart';

/// Svuota Cestino on Graph (#378): the messages of Posta eliminata itself, not those of the folders under it.
class GraphTrash(final GraphHttp _graph) {
  late final _batch = GraphBatch(_graph);

  /// The whole Posta eliminata. An immutable id stays the same in every folder.
  Future<Result<TrashedIds>> list() => oauthGuard(
    () async => Ok({
      await for (final page in _pages())
        for (final id in page) id: null,
    }),
  );

  /// `permanentDelete` of the [ids] still in Posta eliminata: an immutable id works wherever the message is, so the
  /// folder is read right before. What is throttled is tried once more, as any request, but after the same read.
  Future<TrashPurge> purge(Set<String> ids, Future<Set<String>> Function(Set<String> ids) confirm) async {
    final deleted = <String>{};
    Future<Set<String>> ready(Set<String> ids) async {
      final there = await _still(ids);
      return there.isEmpty ? there : there.intersection(await confirm(there));
    }

    final done = await oauthGuard<void>(() async {
      for (var again = true; ; again = false) {
        final go = await ready(ids.difference(deleted));
        try {
          final refused = await _delete(go, deleted, _permanently);
          // Gone since the read, or a mailbox without `permanentDelete` (GraphPurge): the ordinary DELETE of those
          // still there, which takes them out of Posta eliminata into the recoverable items.
          if (refused.isNotEmpty) await _delete(await ready(refused), deleted, _ordinary);
          return const Ok(null);
        } on OAuthFailed catch (e) {
          if (e.failure case final RateLimitFailure limit when again) {
            await _graph.waitOut(limit);
          } else {
            rethrow;
          }
        }
      }
    });
    return TrashPurge(
      deleted: deleted,
      failure: switch (done) {
        Ok() => null,
        Err(:final failure) => failure,
      },
    );
  }

  static const _permanently = ('POST', '/permanentDelete');
  static const _ordinary = ('DELETE', '');

  /// Deletes [ids] with one batch of [request] (method and end of the path), each one that went added to [deleted];
  /// those without an answer for it (404, 405, 501) are returned. A failure is thrown after every answer was read.
  Future<Set<String>> _delete(Set<String> ids, Set<String> deleted, (String, String) request) async {
    if (ids.isEmpty) return const {};
    final (method, end) = request;
    final paths = {for (final id in ids) 'messages/$id$end': id};
    final answers = await _batch.send(method, [...paths.keys]);
    final refused = <String>{};
    Failure? failure;
    for (final MapEntry(key: path, value: id) in paths.entries) {
      switch (answers[path]) {
        case final r? when r.statusCode >= 200 && r.statusCode < 300:
          deleted.add(id);
        case final r? when request == _permanently && const {404, 405, 501}.contains(r.statusCode):
          refused.add(id);
        // The ordinary DELETE exists everywhere: it is the message that does not.
        case final r? when r.statusCode == 404:
          deleted.add(id);
        case final r?:
          // What asks for a new consent or a pause goes first: the others say nothing more.
          final f = _graph.failureOf(r, '/me/messages/*$end');
          if (failure is! AuthFailure && (failure == null || f is AuthFailure || f is RateLimitFailure)) failure = f;
        case null:
          failure ??= const UnexpectedFailure(r'Graph $batch: an answer is missing');
      }
    }
    if (failure != null) throw OAuthFailed(failure);
    return refused;
  }

  /// Those of [ids] in Posta eliminata now: its pages up to the one with the last of them.
  Future<Set<String>> _still(Set<String> ids) async {
    final found = <String>{};
    await for (final page in _pages()) {
      found.addAll(ids.intersection(page));
      if (found.length == ids.length) break;
    }
    return found;
  }

  Stream<Set<String>> _pages() async* {
    var page = await _graph.get('mailFolders/deleteditems/messages', query: {r'$select': 'id', r'$top': '100'});
    while (true) {
      yield {for (final m in jsonObjects(page['value'])) m['id'] as String};
      final next = page['@odata.nextLink'] as String?;
      if (next == null) return;
      page = await _graph.follow(next);
    }
  }
}
