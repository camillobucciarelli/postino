import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:get_it/get_it.dart';

import '../../../core/domain/account.dart';
import '../../../core/domain/inbox_repository.dart' show ConversationMessage;
import '../../../core/domain/mail_action.dart';
import '../../../core/domain/mail_sync.dart';
import 'act_on_conversation.dart';
import 'confirm_delete_permanently.dart';
import 'conversation_actions.dart';
import 'conversation_view.dart';
import 'posta_shortcuts.dart';
import 'snooze_picker.dart';

/// The Azioni of an open Conversazione (#146): its header buttons, the shortcuts and the row menu of its row, on
/// every message. Archivia, Elimina, Ripristina and Posticipa take it out of the list: the next one opens (or it closes); non letto
/// closes it, or the opening would read it again. They reach the messages its view shows only, as the opening.
mixin ConversationActing on State<ConversationView> {
  /// The messages shown, null until the database answers.
  List<ConversationMessage>? get shownMessages;

  /// The Account's Provider, null until the Accounts are known.
  ProviderKind? get provider;

  /// The opening running (or done): it reads what it fetches, so non letto waits for it.
  Future<void> get opening;

  /// Set once the Conversazione closes (on non letto: the messages turning unread must not read it again) or gives way
  /// to the next one: it closes nothing more.
  bool closing = false;

  bool get _starred => shownMessages?.any((m) => m.message.isStarred) ?? false;

  @override
  void initState() {
    super.initState();
    widget.cursor
      ?..act = _onShortcut
      ..apply = applyAction;
  }

  @override
  void dispose() {
    final cursor = widget.cursor;
    if (cursor?.act == _onShortcut) cursor!.act = null;
    if (cursor?.apply == applyAction) cursor!.apply = null;
    snoozeFocus.dispose();
    super.dispose();
  }

  /// The «Posticipa» button, and where its picker goes when it is in the «more» menu: [barKey] and [moreFocus].
  final snoozeKey = GlobalKey();
  final snoozeFocus = FocusNode(debugLabel: 'Posticipa');
  GlobalKey get barKey;
  FocusNode get moreFocus;

  /// Whether Posticipa is offered: not on a Conversazione that is archived, or in the Cestino.
  bool get snoozable => !isTrash(widget.view) && canSnooze([...?shownMessages?.map((m) => m.message)], provider);

  /// Posticipa (its button, `b`): asks when, then as any Azione.
  void openSnooze() {
    final button = snoozeKey.currentContext;
    final anchor = button ?? barKey.currentContext;
    if (anchor == null || !snoozable) return;
    unawaited(
      pickSnooze(anchor, returnFocus: button != null ? snoozeFocus : moreFocus).then((until) {
        if (until != null && mounted) applyAction(Snooze(until));
      }),
    );
  }

  /// `y`: the latest Codice di accesso of the Conversazione.
  void copyLatestCode();

  void _onShortcut(PostaAction shortcut) {
    if (shortcut == PostaAction.snooze) return openSnooze();
    if (shortcut == PostaAction.copyCode) return copyLatestCode();
    if (mailActionFor(shortcut, starred: _starred, view: widget.view) case final action?) applyAction(action);
  }

  /// Applies [action] to the whole Conversazione, then moves on or closes; Elimina definitivamente once confirmed.
  void applyAction(MailAction action) => whenConfirmed(context, action, () => _apply(action));

  void _apply(MailAction action) {
    final messages = shownMessages;
    if (messages == null || messages.isEmpty) return;
    final ids = [for (final m in messages) m.message.id];
    final (accountId, conversationId) = (widget.accountId, widget.conversationId);
    if (action is MarkUnread) {
      final sync = GetIt.I<MailSync>();
      final choice = chooseRead(accountId, conversationId);
      unawaited(sync.act(accountId, ids, action));
      // The opening reads what it fetches: after it, non letto again on all of them, unless letto came since.
      unawaited(
        opening.then((_) async {
          if (!isLatestRead(accountId, conversationId, choice)) return;
          await sync.act(accountId, await idsHere(accountId, conversationId, view: widget.view), action);
        }),
      );
    } else {
      if (action is MarkRead) chooseRead(accountId, conversationId);
      final offer = actOnConversation(context, accountId, ids, action);
      // An opening still running brings older messages: they get it too, under the same Annulla.
      unawaited(opening.then((_) => reachOlder(accountId, conversationId, ids, action, offer, view: widget.view)));
    }
    if (leavesList(action, widget.view)) return leaveConversation();
    if (action is MarkUnread) closeConversation();
  }

  /// The Conversazione left the list: the next one opens, or this one closes.
  void leaveConversation() {
    closing = true;
    if (!(widget.cursor?.leave?.call((widget.accountId, widget.conversationId)) ?? false)) closeConversation();
  }

  /// Closes the Conversazione: the list takes its place, or the empty pane beside it.
  void closeConversation() {
    closing = true;
    widget.onBack();
  }

  /// The state of the bar's toggles: the Conversazione has the Stella; every message is read.
  bool get starred => _starred;
  bool get allRead => shownMessages?.every((m) => m.message.isRead) ?? true;
}
