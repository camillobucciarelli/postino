import 'package:enough_mail/enough_mail.dart' show ImapClient, ImapException, MessageSequence;

import '../../domain/mail_action.dart';
import '../../domain/message.dart';
import '../../domain/result.dart';
import 'imap_failure.dart';
import 'imap_flags.dart';
import 'imap_folder_sync.dart' show search;
import 'imap_folders.dart';
import 'imap_lookup.dart' show messageIdCriteria;
import 'imap_session.dart';

/// Moves a message between folders and finds the folder a [Placement] means; the folders Archivia and Elimina need
/// are created when the Account has none. Deletes one for good too.
class ImapMoves(final ImapSession _session, final Future<ImapFolder> Function(ImapClient c, String name) _ensure) {
  /// The folder for [placement] among [folders]: the inbox, the Cestino (created as «Trash» if missing) or the
  /// archive (`\Archive`, iCloud's «Archive», else «Archivio» created at the first Archivia); Posticipati by its
  /// name, created at the first Posticipa.
  Future<ImapFolder> folderFor(ImapClient c, List<ImapFolder> folders, Placement placement) async {
    bool isTheOne(ImapFolder f) => switch (placement) {
      Placement.inbox => f.role == FolderRole.inbox,
      // What is deleted for good is in the Cestino.
      Placement.trash || Placement.deleted => f.role == FolderRole.trash,
      Placement.archive => f.role == FolderRole.archive,
      Placement.snoozed => f.isSnoozed,
    };
    final name = switch (placement) {
      Placement.inbox => 'INBOX',
      Placement.trash || Placement.deleted => 'Trash',
      Placement.archive => 'Archivio',
      Placement.snoozed => snoozedLabelName,
    };
    return folders.where(isTheOne).firstOrNull ?? await _ensure(c, name);
  }

  /// Moves [at] to [target]: `UID MOVE`, or without MOVE COPY, `\Deleted` and EXPUNGE of that UID.
  /// A refusal of the server (a folder deleted elsewhere) is [RejectedFailure].
  Future<void> move(ImapClient c, ImapPlace at, ImapFolder target) async {
    await selectFolder(c, at.folder.path, condstore: _session.condstore);
    final uid = MessageSequence.fromId(at.uid, isUid: true);
    try {
      if (_session.move) {
        await c.uidMove(uid, targetMailboxPath: target.path);
        return;
      }
      // A COPY done by an earlier try that failed before the EXPUNGE must not be repeated.
      if (!await _copied(c, at, target)) await c.uidCopy(uid, targetMailboxPath: target.path);
      await c.uidMarkDeleted(uid);
      await _expunge(c, uid);
    } on ImapException catch (e) {
      throw _refusal(c, e, 'the move to ${target.path}');
    }
  }

  /// Deletes [at] for good (#378), `\Deleted` and EXPUNGE of that UID in its folder: the caller read that it is the
  /// Cestino. A UID gone since is no longer there to delete. A refusal of the server is [RejectedFailure].
  Future<void> purge(ImapClient c, ImapPlace at) async {
    await selectFolder(c, at.folder.path, condstore: _session.condstore);
    final uid = MessageSequence.fromId(at.uid, isUid: true);
    try {
      await c.uidMarkDeleted(uid);
      try {
        await _expunge(c, uid);
      } on ImapException {
        // Left marked, the sync would take it for gone and another client's EXPUNGE would delete it.
        if (c.isConnected) await c.uidMarkUndeleted(uid);
        rethrow;
      }
    } on ImapException catch (e) {
      throw _refusal(c, e, 'the deletion');
    }
  }

  // ponytail: without UIDPLUS a plain EXPUNGE also takes the other messages marked \Deleted; UIDPLUS is
  // everywhere in practice.
  Future<void> _expunge(ImapClient c, MessageSequence uid) => _session.uidPlus ? c.uidExpunge(uid) : c.expunge();

  /// What [e], the answer to [what], means: a connection lost is [e] itself; a refusal for now keeps the Azione queued;
  /// the rest (no such folder, BAD) is final.
  static Exception _refusal(ImapClient c, ImapException e, String what) {
    if (!c.isConnected || e.message == 'timeout') return e;
    if (_temporary.hasMatch(e.message ?? '')) return const ImapFailed(OfflineFailure());
    return ImapFailed(RejectedFailure('the server refused $what'));
  }

  /// Whether [target] already holds the message of [at] (by Message-ID); [at]'s folder is selected again after.
  Future<bool> _copied(ImapClient c, ImapPlace at, ImapFolder target) async {
    final r = await c.uidFetchMessages(
      MessageSequence.fromId(at.uid, isUid: true),
      '(UID BODY.PEEK[HEADER.FIELDS (MESSAGE-ID)])',
      responseTimeout: ImapSession.timeout,
    );
    final criteria = switch (r.messages
        .where((m) => m.uid == at.uid)
        .firstOrNull
        ?.getHeaderValue('message-id')
        ?.trim()) {
      final id? => messageIdCriteria(id),
      null => null,
    };
    if (criteria == null) return false;
    await selectFolder(c, target.path, condstore: _session.condstore);
    final found = (await search(c, criteria)).isNotEmpty;
    await selectFolder(c, at.folder.path, condstore: _session.condstore);
    return found;
  }
}

/// The response codes that say try again (RFC 5530): the server is unavailable, in trouble, or the mailbox in use.
final _temporary = RegExp(r'\[(UNAVAILABLE|SERVERBUG|INUSE|LIMIT)\]', caseSensitive: false);
