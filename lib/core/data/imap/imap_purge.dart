import 'package:enough_mail/enough_mail.dart' show ImapClient, ImapException, Mailbox, MessageSequence;

import '../../domain/action_outcome.dart';
import '../message_id_of.dart';
import 'imap_failure.dart';
import 'imap_folders.dart';
import 'imap_lookup.dart' show messageIdCriteria;
import 'imap_message_parser.dart';
import 'imap_moves.dart' show expungeUid;
import 'imap_session.dart';

/// Elimina definitivamente on IMAP (#378): `\Deleted` and EXPUNGE of one UID of the Cestino. In doubt it deletes
/// nothing: here a folder the server refuses is a failure, never a message gone, as the caller forgets a message gone.
class ImapPurge(final ImapSession _session, final MessageIdOf _messageIdOf) {
  /// Deletes the message [id] if it is in the Cestino among [folders]; elsewhere it is [ActionConflict].
  /// An id of the Cestino answers for itself: with the same UIDVALIDITY and no UID the message is gone, and another
  /// with its Message-ID is a copy. Any other id says nothing once its UID is gone (a move gives a new one): then it is
  /// the message of the Cestino with the same Message-ID, if there is exactly one. None or several is
  /// [ActionMessageGone], and the sync brings what is there.
  Future<ActionOutcome> call(
    ImapClient c,
    List<ImapFolder> folders,
    String id,
    Future<void> Function()? beforeWrite,
  ) async {
    final was = parseImapMessageId(id);
    if (was == null) return const ActionMessageGone();
    final folder = folders.where((f) => f.path == was.path).firstOrNull;
    if (folder != null && (await _select(c, folder)).uidValidity == was.uidValidity) {
      if (await _has(c, was.uid)) {
        if (folder.role != FolderRole.trash) return ActionConflict(folder.placement);
        await beforeWrite?.call();
        return _expunge(c, was.uid);
      }
      if (folder.role == FolderRole.trash) return const ActionMessageGone();
    }
    final messageId = await _messageIdOf(id);
    final criteria = messageId == null ? null : messageIdCriteria(messageId);
    if (criteria == null) return const ActionMessageGone();
    final found = <(ImapFolder, int)>[];
    for (final f in folders.where((f) => f.role == FolderRole.trash)) {
      await _select(c, f);
      found.addAll([for (final uid in await _search(c, criteria)) (f, uid)]);
    }
    if (found.length != 1) return const ActionMessageGone();
    final (trash, uid) = found.single;
    await _select(c, trash);
    await beforeWrite?.call();
    return _expunge(c, uid);
  }

  Future<Mailbox> _select(ImapClient c, ImapFolder folder) => _asked(
    c,
    'to open ${folder.path}',
    () => c.selectMailboxByPath(folder.path, enableCondStore: _session.condstore),
  );

  /// The UIDs of the selected folder matching [criteria], those marked `\Deleted` too: an earlier try that stopped
  /// before the EXPUNGE left the message so.
  Future<List<int>> _search(ImapClient c, String criteria) => _asked(c, 'the search', () async {
    final r = await c.uidSearchMessages(searchCriteria: criteria, responseTimeout: ImapSession.timeout);
    final found = r.matchingSequence;
    return found == null || found.isEmpty ? const [] : found.toList();
  });

  /// Whether [uid] is in the selected folder, marked `\Deleted` or not.
  Future<bool> _has(ImapClient c, int uid) => _asked(c, 'the read', () async {
    final r = await c.uidFetchMessages(
      MessageSequence.fromId(uid, isUid: true),
      '(UID FLAGS)',
      responseTimeout: ImapSession.timeout,
    );
    return r.messages.any((m) => m.uid == uid);
  });

  /// Deletes [uid] of the selected folder. One gone since the read is no longer there to delete.
  Future<ActionOutcome> _expunge(ImapClient c, int uid) => _asked(c, 'the deletion', () async {
    final sequence = MessageSequence.fromId(uid, isUid: true);
    await c.uidMarkDeleted(sequence);
    try {
      await expungeUid(c, sequence, uidPlus: _session.uidPlus);
    } on ImapException {
      // Left marked, the sync would take it for gone and another client's EXPUNGE would delete it.
      if (c.isConnected) await c.uidMarkUndeleted(sequence);
      rethrow;
    }
    return const ActionApplied();
  });

  static Future<T> _asked<T>(ImapClient c, String what, Future<T> Function() ask) async {
    try {
      return await ask();
    } on ImapException catch (e) {
      throw imapRefusal(c, e, what);
    }
  }
}
