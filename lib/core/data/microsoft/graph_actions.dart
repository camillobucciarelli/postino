import '../../domain/action_outcome.dart';
import '../../domain/mail_action.dart';
import '../../domain/message.dart';
import '../../domain/result.dart';
import '../message_id_of.dart';
import '../oauth/oauth_failed.dart';
import 'graph_flags.dart';
import 'graph_folders.dart';
import 'graph_lookup.dart';
import 'graph_moves.dart';
import 'graph_place.dart';
import 'graph_purge.dart';

/// The Azioni on Graph (ADR 0008): the message is read once (flags, folder, etag), compared with the expected and
/// the wanted value, and written only if needed. Letto and Stella are written with `If-Match` on the etag; Archivia,
/// Elimina, Ripristina, Posticipa and the Etichette (folders) are a move, Elimina definitivamente a [GraphPurge].
/// Failures are thrown as [OAuthFailed].
class GraphActions(
  final GraphFolders _folders,
  final GraphLookup _lookup,
  final GraphFlags _flags,
  final GraphMoves _moves,
  final GraphPurge _purge,
  final MessageIdOf _messageIdOf,
) {
  /// Reads again at most this many times when the etag moved, or the message went, under the write.
  static const _tries = 3;

  /// Applies [action] to [messageId]; [expected] null forces it. A message gone, also by its Message-ID, is
  /// [ActionMessageGone].
  Future<ActionOutcome> apply(
    String messageId,
    MailAction action,
    Object? expected,
    Future<void> Function()? beforeWrite,
  ) async {
    for (var i = 0; i < _tries; i++) {
      final at = await _locate(messageId, byMessageId: action is! DeletePermanently);
      if (at == null) return const ActionMessageGone();
      final current = await _value(at, action);
      // Already as wanted: nothing to write.
      if (current == action.wanted) return const ActionApplied(already: true);
      // Another folder or flag changed is another attribute: not a Conflitto.
      if (action.stoppedBy(current, expected: expected)) {
        return ActionConflict(current, movedTo: at.id == messageId ? null : at.id);
      }
      await beforeWrite?.call();
      try {
        if (await _write(at, action)) return const ActionApplied();
      } on OAuthFailed catch (e) {
        // Gone or renamed between the read and the write: locate it again (by Message-ID), which tells which.
        if (e.failure is! NotFoundFailure) rethrow;
      }
    }
    throw const OAuthFailed(UnexpectedFailure('the message kept changing under the write'));
  }

  /// The message by its id; if that is gone, [byMessageId], by the Message-ID the app remembers for it. Not to delete it
  /// for good (#378): the ids are immutable, so an id gone is a message gone, and what has its Message-ID is a copy.
  Future<GraphPlace?> _locate(String id, {required bool byMessageId}) async {
    if (await _lookup.read(id) case final at?) return at;
    final messageId = byMessageId ? await _messageIdOf(id) : null;
    return messageId == null ? null : _lookup.byInternetMessageId(messageId);
  }

  /// The value of the attribute of [action] at [at]: a folder that is neither the inbox, the Cestino nor
  /// Posticipati is archived.
  Future<Object> _value(GraphPlace at, MailAction action) async => switch (action) {
    MarkRead() || MarkUnread() => at.isRead,
    Star() || Unstar() => at.flagged,
    Archive() || Delete() || DeletePermanently() || Restore() || Snooze() => switch (await _folders.labelOf(
      at.folderId,
    )) {
      inboxLabelId => Placement.inbox,
      trashLabelId => Placement.trash,
      final id when id == await _folders.snoozedId() => Placement.snoozed,
      _ => Placement.archive,
    },
    ApplyLabel(:final labelId) || RemoveLabel(:final labelId) => await _folders.labelOf(at.folderId) == labelId,
  };

  /// One write; false when the etag moved since the read.
  Future<bool> _write(GraphPlace at, MailAction action) async {
    switch (action) {
      case MarkRead() || MarkUnread() || Star() || Unstar():
        return _flags.write(at, action);
      case Archive():
        await _moves.move(at.id, GraphMoves.archive);
      case Snooze():
        await _moves.snooze(at.id);
      case Delete():
        await _moves.move(at.id, GraphMoves.trash);
      case DeletePermanently():
        // ponytail: Graph documents no condition (`If-Match`) for `permanentDelete`, and a move keeps the id: restored
        // elsewhere since the read, an instant ago, it goes all the same.
        await _purge(at.id);
      case ApplyLabel(:final labelId):
        await _moves.move(at.id, GraphMoves.folderOf(labelId));
      case Restore():
        await _moves.move(at.id, GraphMoves.inbox);
      case RemoveLabel():
        // A message is in one folder only: out of it is back in the inbox.
        // ponytail: the inbox even if it came from the archive; remember the folder it left if that matters.
        await _moves.move(at.id, GraphMoves.inbox);
    }
    return true;
  }
}
