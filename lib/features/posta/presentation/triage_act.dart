import 'dart:async';

import 'package:get_it/get_it.dart';

import '../../../core/domain/inbox_repository.dart';
import '../../../core/domain/mail_action.dart';
import '../../../core/domain/mail_sync.dart';
import '../../../core/domain/message.dart';
import '../../../core/domain/platform_services.dart';
import '../../../core/domain/result.dart';
import '../../../design_system/design_system.dart' show PostinoMotion;
import 'act_on_conversation.dart';

/// An Azione of the Sessione di smistamento on a whole Conversazione of the posta in arrivo, and its Annulla, which
/// has no deadline: within `undoWindow` the voci are still held and leave the queue, later the opposite Azione puts
/// every message back as it was.
class TriageAct(final String accountId, final String conversationId, final MailAction action) {
  final _sync = GetIt.I<MailSync>();
  final _offer = UndoOffer(GetIt.I<Clock>().now().add(PostinoMotion.undoWindow));

  /// The messages it reached, as they were before it.
  final _before = <Message>[];
  final _ids = <String>[];

  /// Here at once and queued; the older messages the sync window left out follow, once fetched.
  Future<void> apply() async {
    if (action is MarkRead) chooseRead(accountId, conversationId);
    _before.addAll(await _shown());
    _ids.addAll([for (final m in _before) m.id]);
    await _sync.act(accountId, _ids, action, hold: PostinoMotion.undoWindow);
    unawaited(_older());
  }

  Future<void> _older() async {
    if (await _sync.completeConversation(accountId, conversationId) is! Ok || _offer.taken) return;
    _before.addAll([
      for (final m in await _shown())
        if (!_ids.contains(m.id)) m,
    ]);
    await reachOlder(accountId, conversationId, _ids, action, _offer, view: inboxLabelId);
  }

  /// Annulla; call it once [apply] is done.
  Future<void> undo() async {
    _offer.taken = true;
    if (action is MarkRead) chooseRead(accountId, conversationId);
    // Still held: the Provider never hears of them. What is left is what already went, or was about to.
    await _sync.cancelAction(accountId, _ids, action);
    final now = await messagesOf(accountId, conversationId);
    final back = <MailAction, List<String>>{};
    for (final was in _before) {
      final opposite = _opposite(was);
      // A Provider with folders gives a moved message a new id; the Message-ID stays.
      final m =
          now.where((m) => m.id == was.id).firstOrNull ?? now.where((m) => m.messageId == was.messageId).firstOrNull;
      if (opposite != null && m != null) back.putIfAbsent(opposite, () => []).add(m.id);
    }
    for (final MapEntry(key: opposite, value: ids) in back.entries) {
      // Nothing on those already back as they were. Not awaited: here at once, but it completes only after the Provider.
      unawaited(_sync.act(accountId, ids, opposite));
    }
  }

  /// What gives [was] back the value [action] changed; null when it had it already.
  MailAction? _opposite(Message was) => switch (action) {
    MarkRead() => was.isRead ? null : const MarkUnread(),
    Star() => was.isStarred ? null : const Unstar(),
    Unstar() => was.isStarred ? const Star() : null,
    Archive() => was.labelIds.contains(inboxLabelId) ? const Restore(archivedToo: true) : null,
    // A reply in Inviati, or an archived message, leaves the Cestino without coming to the posta in arrivo.
    Delete() => was.labelIds.contains(inboxLabelId) ? const Restore(archivedToo: true) : const Archive(),
    MarkUnread() || Restore() || ApplyLabel() || RemoveLabel() => throw UnsupportedError('$action in a Sessione'),
  };

  Future<List<Message>> _shown() => messagesOf(accountId, conversationId, view: inboxLabelId);
}

/// The messages of the Conversazione here now; with [view], only those it shows.
Future<List<Message>> messagesOf(String accountId, String conversationId, {String? view}) async => [
  for (final m in await GetIt.I<InboxRepository>().watchConversation(accountId, conversationId, view: view).first)
    m.message,
];

/// Annulla of the Etichette changed on a Conversazione of the Sessione: from what its messages have now back to
/// [before]. An Etichetta just put on by a Provider with folders may still be held: then it never leaves the device.
Future<void> undoLabels(String accountId, String conversationId, List<Message> before) async {
  final sync = GetIt.I<MailSync>();
  final mine = {for (final l in await GetIt.I<InboxRepository>().watchLabels(accountId).first) l.id};
  for (final m in await messagesOf(accountId, conversationId)) {
    final was = before.where((b) => b.id == m.id || b.messageId == m.messageId).firstOrNull;
    if (was == null) continue;
    for (final id in m.labelIds.where((l) => mine.contains(l) && !was.labelIds.contains(l))) {
      if (!await sync.cancelAction(accountId, [m.id], ApplyLabel(id))) {
        unawaited(sync.act(accountId, [m.id], RemoveLabel(id)));
      }
    }
    for (final id in was.labelIds.where((l) => mine.contains(l) && !m.labelIds.contains(l))) {
      unawaited(sync.act(accountId, [m.id], ApplyLabel(id)));
    }
  }
}

/// Whether the Etichette of a Conversazione changed from [before] to [after].
bool labelsChanged(List<Message> before, List<Message> after) {
  Set<(String, String)> of(List<Message> messages) => {
    for (final m in messages)
      for (final l in m.labelIds) (m.messageId, l),
  };
  final (a, b) = (of(before), of(after));
  return a.length != b.length || !a.containsAll(b);
}
