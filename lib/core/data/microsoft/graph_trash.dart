import '../../domain/result.dart';
import '../../domain/trash_purge.dart';
import '../json_objects.dart';
import '../oauth/oauth_failed.dart';
import '../oauth/oauth_guard.dart';
import 'graph_batch.dart';
import 'graph_http.dart';
import 'graph_purge.dart';

/// Svuota Cestino on Graph (#378): the messages of Posta eliminata itself, not those of the folders under it.
class GraphTrash(final GraphHttp _graph, final GraphPurge _purge) {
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
    final done = await oauthGuard<void>(() async {
      for (var again = true; ; again = false) {
        final there = await _still(ids.difference(deleted));
        final go = there.isEmpty ? there : there.intersection(await confirm(there));
        if (go.isEmpty) return const Ok(null);
        try {
          await _delete(go, deleted);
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

  /// Deletes [ids], each one that went added to [deleted]; a failure is thrown after every answer was read.
  Future<void> _delete(Set<String> ids, Set<String> deleted) async {
    final paths = {for (final id in ids) 'messages/$id/permanentDelete': id};
    final answers = await _batch.send('POST', [...paths.keys]);
    final unsupported = <String>{};
    Failure? failure;
    for (final MapEntry(key: path, value: id) in paths.entries) {
      switch (answers[path]) {
        case final r? when r.statusCode >= 200 && r.statusCode < 300:
          deleted.add(id);
        // Gone since the read, or a mailbox without `permanentDelete`.
        case final r? when const {404, 405, 501}.contains(r.statusCode):
          unsupported.add(id);
        case final r?:
          // What asks for a new consent or a pause goes first: the others say nothing more.
          final f = _graph.failureOf(r, '/me/messages/*/permanentDelete');
          if (failure is! AuthFailure && (failure == null || f is AuthFailure || f is RateLimitFailure)) failure = f;
        case null:
          failure ??= const UnexpectedFailure(r'Graph $batch: an answer is missing');
      }
    }
    for (final id in unsupported) {
      try {
        await _purge(id, retryThrottled: false);
      } on OAuthFailed catch (e) {
        if (e.failure is! NotFoundFailure) rethrow;
      }
      deleted.add(id);
    }
    if (failure != null) throw OAuthFailed(failure);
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
