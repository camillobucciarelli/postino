import '../../domain/message.dart';
import '../../domain/result.dart';
import '../../domain/trash_purge.dart';
import '../json_objects.dart';
import '../oauth/oauth_failed.dart';
import '../oauth/oauth_guard.dart';
import 'gmail_http.dart';

/// Svuota Cestino on Gmail (#378): the messages with the label TRASH, which has no folders under it.
class GmailTrash(final GmailHttp _gmail) {
  /// The ids of one `messages.list` page, the most Gmail gives: also the messages of one `messages.batchDelete`.
  static const batch = 500;

  /// The tries after a quota hit: 1, 2 and 4 s of wait.
  static const _retries = 3;

  /// The whole Cestino, newest first. A Gmail id never changes.
  Future<Result<TrashedIds>> list() => oauthGuard(
    () async => Ok({
      await for (final page in _pages())
        for (final id in page) id: null,
    }),
  );

  /// One `messages.batchDelete` (50 quota units) of the [ids] the Cestino still lists: Gmail itself deletes whatever it
  /// is given, in the Cestino or not. It deletes all of them or answers an error.
  Future<TrashPurge> purge(Set<String> ids, Future<Set<String>> Function(Set<String> ids) confirm) async {
    final done = await oauthGuard(() async {
      for (var n = 0; ; n++) {
        final there = await _still(ids);
        if (there.isEmpty) return Ok(there);
        final go = there.intersection(await confirm(there));
        if (go.isEmpty) return Ok(go);
        try {
          await _gmail.send('POST', 'messages/batchDelete', body: {'ids': go.toList()}, retryQuota: false);
          return Ok(go);
        } on OAuthFailed catch (e) {
          // With an end given, the Account waits for it. Without one, the Cestino is read again after the wait.
          if (e.failure case RateLimitFailure(retryAfter: null) when n < _retries) {
            await _gmail.backoff(n);
          } else {
            rethrow;
          }
        }
      }
    });
    return switch (done) {
      Ok(:final value) => TrashPurge(deleted: value),
      Err(:final failure) => TrashPurge(failure: failure),
    };
  }

  /// Those of [ids] in the Cestino now: its pages (5 units each) up to the one with the last of them.
  Future<Set<String>> _still(Set<String> ids) async {
    final found = <String>{};
    await for (final page in _pages()) {
      found.addAll(ids.intersection(page));
      if (found.length == ids.length) break;
    }
    return found;
  }

  Stream<Set<String>> _pages() async* {
    String? token;
    do {
      final r = await _gmail.get(
        'messages',
        query: {'labelIds': trashLabelId, 'includeSpamTrash': 'true', 'maxResults': '$batch', 'pageToken': ?token},
      );
      yield {for (final m in jsonObjects(r['messages'])) m['id'] as String};
      token = r['nextPageToken'] as String?;
    } while (token != null);
  }
}
