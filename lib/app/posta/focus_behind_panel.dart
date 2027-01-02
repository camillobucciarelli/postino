import 'package:flutter/widgets.dart';

import '../../features/posta/presentation/conversation_view.dart';
import '../../features/posta/presentation/message_list.dart';

/// After Invia or Chiudi of the panel the focus goes back (ADR 0014) to the [conversation] the message was started
/// from, if the page in front still shows it; else to the list, on the row it was on; else to [before], what had it
/// when the panel opened; else to the first thing of the page. [pages]: the node over all of them.
void focusBehindPanel(FocusNode pages, {(String, String)? conversation, FocusNode? before}) {
  final inFront = [
    for (final n in pages.traversalDescendants)
      if (n.context case final context? when ModalRoute.of(context)?.isCurrent ?? true) n,
  ];
  T? around<T extends Widget>(FocusNode n) => n.context?.findAncestorWidgetOfExactType<T>();
  bool inConversation(FocusNode n) {
    final view = around<ConversationView>(n);
    return view != null && conversation == (view.accountId, view.conversationId);
  }

  final node =
      (conversation == null ? null : inFront.where(inConversation).firstOrNull) ??
      // The list is one stop of Tab: its current row.
      inFront.where((n) => around<MessageList>(n) != null).firstOrNull ??
      (inFront.contains(before) ? before : null) ??
      inFront.firstOrNull;
  node?.requestFocus();
}
