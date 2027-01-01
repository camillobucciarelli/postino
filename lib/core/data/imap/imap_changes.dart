import 'package:enough_mail/enough_mail.dart' show ImapClient;

import '../../domain/message.dart';
import '../../domain/platform_services.dart';
import '../../domain/sync_limit.dart';
import 'imap_cursor.dart';
import 'imap_folder_sync.dart';
import 'imap_folders.dart';
import 'imap_lookup.dart';
import 'imap_message_parser.dart';
import 'imap_session.dart';
import 'imap_threads.dart';

/// What changed in the folders since a cursor; `whole` when nothing is left to the next sync.
typedef ImapChange = ({
  List<ImapParsed> messages,
  List<String> removed,
  List<ThreadInput> related,

  /// By id, the Conversazione of those already stored that could not be looked up again: it stays.
  Map<String, String> settled,
  ImapCursor cursor,
  bool whole,
});

/// The messages in the app's cache sent from [since] on, and those with a Message-ID of [messageIds].
typedef StoredHeaders = Future<List<Message>> Function({required DateTime since, required Set<String> messageIds});

/// The incremental sync over the folders of an Account (ADR 0008): it opens only those that may have changed, and with
/// a [SyncLimit] it gives what it read in time (#427).
class ImapChanges(
  final ImapSession _session,
  final ImapFolderSync _folders,
  final ImapLookup _lookup,
  final Clock _clock,
  final StoredHeaders? _headers,
) {
  /// The changes of [listed] since [was]; [stored] are the ids in the app's cache, [since] the start of the window.
  Future<ImapChange> read(
    ImapClient c,
    List<ListedFolder> listed,
    ImapCursor was,
    DateTime since, {
    required Iterable<String> stored,
    SyncLimit? limit,
  }) async {
    final ids = <String, List<ImapId>>{};
    for (final id in stored) {
      if (parseImapMessageId(id) case final p?) (ids[p.path] ??= []).add(p);
    }
    final deltas = <String, FolderDelta>{};
    // Left as they were: not changed, refused by the server, or out of time.
    final kept = <String, FolderState>{};
    var cut = false;
    for (final l in limit == null ? listed : _ordered(listed, limit.first)) {
      final f = l.folder;
      final state = was.folders[f.path];
      final mine = ids[f.path] ?? const <ImapId>[];
      if (!cut && !_unchanged(l, state, mine)) {
        Future<FolderDelta?> sync() => unlessGone(
          () => state == null ? _folders.window(c, f, since) : _folders.changes(c, f, state, since, stored: mine),
        );
        // ponytail: an inbox too big for the time left is not stored in part; pages of it if that happens.
        final done = f.role == FolderRole.inbox ? (value: await sync()) : await _within(limit, sync);
        cut = done == null;
        if (done?.value case final delta?) {
          deltas[f.path] = delta;
          continue;
        }
      }
      // Listed but refused (gone since the LIST, or not readable): as it was too, until the next sync.
      if (state != null) kept[f.path] = state;
    }

    final messages = [for (final d in deltas.values) ...d.messages];
    final inputs = [for (final m in messages) threadInput(m)];
    final related = cut
        ? null
        : await _within(limit, () => _lookup.related(c, [for (final l in listed) l.folder], inputs, inputs));
    // Without that lookup they go where the app's cache says, and are not followed in the cursor: as the stored messages
    // never followed, they come again whole at the next sync, which can look in every folder.
    // ponytail: a reply whose parent is only in a folder not read yet changes Conversazione then, and does not bring back
    // one in Posticipati; every other parent of the window is in the cache.
    final again = related == null ? _lookup.unresolved(inputs) : const <String>{};
    final cached = again.isEmpty
        ? const <Message>[]
        : await _cached([
            for (final i in inputs)
              if (again.contains(i.message.id)) i,
          ]);

    final removed = <String>[];
    final states = <String, FolderState>{};
    for (final l in listed) {
      final path = l.folder.path;
      final d = deltas[path];
      if (d == null) {
        if (kept[path] case final state?) states[path] = state;
        continue;
      }
      final old = was.folders[path];
      // Out of time, a message gone from here may be in a folder not read yet: it goes at the next sync, which hears of
      // it again, instead of disappearing meanwhile. Not with a new UIDVALIDITY: those ids are no longer anything.
      final later = cut && old != null && old.uidValidity == d.state.uidValidity;
      if (!later) removed.addAll(d.removed);
      states[path] = (later && d.removed.isNotEmpty ? d.state.stillWith(old, _uids(d.removed)) : d.state).without(
        _uids([
          for (final m in d.messages)
            if (again.contains(m.message.id)) m.message.id,
        ]),
      );
    }
    // A folder gone (deleted or renamed elsewhere) takes its messages along.
    for (final MapEntry(key: path, value: s) in was.folders.entries) {
      if (states.containsKey(path)) continue;
      if (cut) {
        states[path] = s;
      } else {
        removed.addAll([for (final u in s.uids) imapMessageId(path, s.uidValidity, u)]);
      }
    }
    return (
      messages: messages,
      removed: removed,
      related: related?.value ?? _known(inputs, again, cached),
      settled: _settled(inputs, again, cached),
      cursor: ImapCursor(states),
      whole: !cut && again.isEmpty,
    );
  }

  /// The [cached] messages to thread with: not the copies of those of the batch that it can place by itself.
  static List<ThreadInput> _known(List<ThreadInput> inputs, Set<String> again, List<Message> cached) {
    final placed = {
      for (final i in inputs)
        if (!again.contains(i.message.id)) i.message.messageId,
    };
    return [
      for (final m in cached)
        if (!placed.contains(m.messageId)) settledInput(m),
    ];
  }

  /// By id, the Conversazione the [cached] copy of each of [again] is in: by its Message-ID too, as its id changes when it
  /// moves. A copy that is a Conversazione of its own (in Spam) says nothing of another, and one now
  /// in Spam leaves the one it had (#185).
  static Map<String, String> _settled(List<ThreadInput> inputs, Set<String> again, List<Message> cached) {
    final byId = {for (final m in cached) m.id: m.conversationId};
    final byHeader = {
      for (final m in cached)
        if (m.messageId.isNotEmpty && m.conversationId != m.id) m.messageId: m.conversationId,
    };
    return {
      for (final i in inputs)
        if (again.contains(i.message.id) && !i.message.labelIds.contains(spamLabelId))
          i.message.id: ?byId[i.message.id] ?? byHeader[i.message.messageId],
    };
  }

  /// What the cache has to thread [replies]: themselves, their parents, and what came in the [threadWindow] before them.
  Future<List<Message>> _cached(List<ThreadInput> replies) async {
    final oldest = replies.map((r) => r.message.date).reduce((a, b) => a.isBefore(b) ? a : b);
    return await _headers?.call(
          since: oldest.subtract(threadWindow),
          messageIds: {
            for (final r in replies) ...{r.message.messageId, ?r.inReplyTo},
          }..remove(''),
        ) ??
        const [];
  }

  /// The inbox, the Etichette of [first], then the others.
  static List<ListedFolder> _ordered(List<ListedFolder> listed, Set<String> first) {
    int rank(ListedFolder l) => l.folder.role == FolderRole.inbox
        ? 0
        : first.contains(l.folder.labelId)
        ? 1
        : 2;
    return [
      for (var r = 0; r < 3; r++)
        for (final l in listed)
          if (rank(l) == r) l,
    ];
  }

  /// Whether the LIST says already that nothing changed in the folder (LIST-STATUS). Never for the inbox: its SELECT
  /// also leaves the folder of the last sync, of which a STATUS may not be up to date (RFC 3501 §6.3.10).
  bool _unchanged(ListedFolder l, FolderState? state, List<ImapId> stored) =>
      state != null &&
      l.folder.role != FolderRole.inbox &&
      l.status.uidValidity == state.uidValidity &&
      _folders.unchanged(state, l.status, followed: state.following(stored).uids);

  /// [read] if it ends within [limit]; null when the time is over. Cut midway it leaves the connection with a command
  /// running and a folder selected, which no other command may find: the connection goes, the next use opens another.
  Future<({T value})?> _within<T>(SyncLimit? limit, Future<T> Function() read) async {
    if (limit == null) return (value: await read());
    final left = limit.until.difference(_clock.now());
    if (left <= Duration.zero) return null;
    return read()
        .then<({T value})?>((v) => (value: v))
        .timeout(
          left,
          onTimeout: () {
            _session.drop();
            return null;
          },
        );
  }

  static Set<int> _uids(List<String> ids) => {for (final id in ids) parseImapMessageId(id)!.uid};
}
