import 'package:enough_mail/enough_mail.dart' show ImapClient, MessageSequence;

import '../../domain/result.dart';
import '../../domain/trash_purge.dart';
import 'imap_asked.dart';
import 'imap_expunge.dart';
import 'imap_failure.dart';
import 'imap_folders.dart';
import 'imap_message_parser.dart';
import 'imap_session.dart';

/// Svuota Cestino on IMAP (#378): the messages of the folder of the Cestino, not those of the folders under it.
class ImapTrash(final ImapSession _session) {
  /// How many UIDs go at a time.
  static const batch = 200;

  /// Every message of the Cestino among [folders], those marked `\Deleted` too, with its Message-ID.
  Future<TrashedIds> list(ImapClient c, List<ImapFolder> folders) async {
    final all = <String, String?>{};
    for (final f in folders.where((f) => f.role == FolderRole.trash)) {
      final validity = (await selectAsked(c, f, condstore: _session.condstore)).uidValidity ?? 0;
      final uids = await searchAsked(c, 'ALL');
      for (var i = 0; i < uids.length; i += batch) {
        final page = uids.skip(i).take(batch).toList();
        final known = await _fetch(c, page, '(UID BODY.PEEK[HEADER.FIELDS (MESSAGE-ID)])');
        for (final uid in page) {
          all[imapMessageId(f.path, validity, uid)] = known[uid] ?? '';
        }
      }
    }
    return all;
  }

  /// Deletes the [ids] still in the Cestino, each one that went added to [deleted]. With the same UIDVALIDITY a UID is
  /// that message and no other; with another one nothing says which message it is, and nothing is deleted.
  Future<void> purge(
    ImapClient c,
    List<ImapFolder> folders,
    Set<String> ids,
    Future<Set<String>> Function(Set<String> ids) confirm,
    Set<String> deleted,
  ) async {
    final trash = folders.where((f) => f.role == FolderRole.trash).toList();
    if (ids.any((id) => !trash.any((f) => f.path == parseImapMessageId(id)?.path))) {
      throw const ImapFailed(UnexpectedFailure('the folder of the Cestino changed'));
    }
    for (final f in trash) {
      final here = {
        for (final id in ids.difference(deleted))
          if (parseImapMessageId(id) case final was? when was.path == f.path) id: was,
      };
      if (here.isEmpty) continue;
      final validity = (await selectAsked(c, f, condstore: _session.condstore)).uidValidity ?? 0;
      if (here.values.any((was) => was.uidValidity != validity)) {
        throw const ImapFailed(UnexpectedFailure('the UIDVALIDITY of the Cestino changed'));
      }
      final present = await _fetch(c, [for (final was in here.values) was.uid], '(UID FLAGS)');
      final there = {
        for (final MapEntry(key: id, value: was) in here.entries)
          if (present.containsKey(was.uid)) id,
      };
      if (there.isEmpty) continue;
      // Before the last check: what it does takes time.
      if (!_session.uidPlus) await _unmarkOthers(c, {for (final id in there) here[id]!.uid});
      final go = there.intersection(await confirm(there));
      if (go.isEmpty) continue;
      await expungeMarked(c, _uids([for (final id in go) here[id]!.uid]), uidPlus: _session.uidPlus);
      deleted.addAll(go);
    }
  }

  /// Without UIDPLUS the EXPUNGE takes every message marked `\Deleted`: those not in [uids] (they came later, or wait
  /// for an Azione) lose the mark first and stay in the Cestino.
  Future<void> _unmarkOthers(ImapClient c, Set<int> uids) async {
    final others = [
      for (final uid in await searchAsked(c, 'DELETED'))
        if (!uids.contains(uid)) uid,
    ];
    if (others.isNotEmpty) await imapAsked(c, 'the change of a flag', () => c.uidMarkUndeleted(_uids(others)));
  }

  /// The [uids] the selected folder has, each with its Message-ID if [what] asks for it, else empty.
  Future<Map<int, String>> _fetch(ImapClient c, List<int> uids, String what) => imapAsked(c, 'the read', () async {
    final r = await c.uidFetchMessages(_uids(uids), what, responseTimeout: ImapSession.timeout);
    return {for (final m in r.messages) ?m.uid: m.getHeaderValue('message-id')?.trim() ?? ''};
  });

  static MessageSequence _uids(List<int> uids) => MessageSequence.fromIds(uids..sort(), isUid: true);
}
