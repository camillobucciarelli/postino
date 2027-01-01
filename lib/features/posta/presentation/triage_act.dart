import 'dart:async';

import 'package:get_it/get_it.dart';

import '../../../core/domain/account.dart';
import '../../../core/domain/mail_action.dart';
import '../../../core/domain/mail_sync.dart';
import '../../../core/domain/message.dart';
import '../../../core/domain/platform_services.dart';
import '../../../core/domain/result.dart';
import '../../../design_system/design_system.dart' show PostinoMotion;
import 'act_on_conversation.dart';
import 'triage_messages.dart';

/// An Azione of the Sessione di smistamento on a whole Conversazione of the posta in arrivo, and its Annulla, which
/// has no deadline: within `undoWindow` the voci are still held and leave the queue, later the opposite Azione puts
/// every message back as it was.
class TriageAct(final Account account, final String conversationId, final MailAction action) {
  /// One already applied elsewhere (in the open Conversazione): [before] and [after] it.
  factory TriageAct.done(
    Account account,
    String conversationId,
    MailAction action, {
    required List<Message> before,
    required List<Message> after,
  }) => TriageAct(account, conversationId, action)
    .._before.addAll(before)
    .._ids.addAll({for (final m in before) m.id, for (final m in after) m.id});

  final _sync = GetIt.I<MailSync>();
  final _offer = UndoOffer(GetIt.I<Clock>().now().add(PostinoMotion.undoWindow));

  /// The messages it reached, as they were before it.
  final _before = <Message>[];
  final _ids = <String>[];

  String get accountId => account.id;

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

  /// Brings here again the messages that [undo] needs: out of the sync window, a message in the Cestino may be no
  /// longer here, as a sync started over drops it. False when that could not be done; nothing else changes.
  Future<bool> bringHere() async {
    if (action is! Delete || (await _now()).length >= _before.length) return true;
    return switch (await _sync.completeConversation(accountId, conversationId)) {
      Ok() || Err(failure: NotFoundFailure()) => true,
      Err() => false,
    };
  }

  Future<Map<String, Message>> _now() async => messagesNow(_before, await messagesOf(accountId, conversationId));

  /// Annulla; call it once [apply] is done. Completes when the messages are back as they were here, the Provider
  /// hears of it after; false, with nothing changed, when they could not be brought here again.
  Future<bool> undo() async {
    _offer.taken = true;
    if (action is MarkRead) chooseRead(accountId, conversationId);
    // Still held: the Provider never hears of them. What is left is what already went, or was about to.
    final held = await _sync.cancelAction(accountId, _ids, action);
    if (!await bringHere()) return false;
    final now = await _now();
    final back = <MailAction, List<String>>{};
    for (final was in _before) {
      final opposite = _opposite(was);
      final m = now[was.id];
      if (opposite != null && m != null) back.putIfAbsent(opposite, () => []).add(m.id);
    }
    // Nothing on those already back as they were.
    for (final MapEntry(:key, :value) in back.entries) {
      await _sync.act(accountId, value, key, replay: false);
    }
    unawaited(_send(folders: action is Delete && !held));
    return true;
  }

  Future<void> _send({required bool folders}) async {
    await _sync.replayActions(accountId);
    if (folders) await backToFolders(account, conversationId, _before);
  }

  /// What gives [was] back the value [action] changed; null when it had it already.
  MailAction? _opposite(Message was) => switch (action) {
    MarkRead() => was.isRead ? null : const MarkUnread(),
    Star() => was.isStarred ? null : const Unstar(),
    Unstar() => was.isStarred ? const Star() : null,
    Archive() || Snooze() => was.labelIds.contains(inboxLabelId) ? const Restore(archivedToo: true) : null,
    // A reply in Inviati, or an archived message, leaves the Cestino without coming to the posta in arrivo; then, on
    // a Provider with folders, back to its own ([backToFolders]).
    Delete() => was.labelIds.contains(inboxLabelId) ? const Restore(archivedToo: true) : const Archive(),
    MarkUnread() ||
    Restore() ||
    DeletePermanently() ||
    ApplyLabel() ||
    RemoveLabel() => throw UnsupportedError('$action in a Sessione'),
  };

  Future<List<Message>> _shown() => messagesOf(accountId, conversationId, view: inboxLabelId);
}
