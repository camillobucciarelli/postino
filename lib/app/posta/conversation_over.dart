import 'package:flutter/material.dart' show Scaffold; // ignore: deprecated_member_use
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

import '../../core/presentation/accounts_signal.dart';
import '../../design_system/design_system.dart';
import '../../features/posta/presentation/new_draft.dart';
import '../../features/posta/presentation/posta_shortcuts.dart';
import 'open_composer.dart';
import 'posta_views.dart';
import 'report_problem_over.dart';

/// Opens a Conversazione as a page over the current one (the Sessione di smistamento, #442); completes when it is
/// closed. Its shortcuts work as in the Posta, and Esc clears a selection first, then closes it (ADR 0014).
Future<void> openConversationOver(BuildContext context, String accountId, String conversationId) {
  final navigator = Navigator.of(context);
  return navigator.push(
    PageRouteBuilder<void>(
      pageBuilder: (_, _, _) =>
          HeroMode(enabled: false, child: _ConversationPage(accountId, conversationId, onClose: navigator.pop)),
    ),
  );
}

class const _ConversationPage(
  final String accountId,
  final String conversationId, {
  required final VoidCallback onClose,
}) extends StatefulWidget {
  @override
  State<_ConversationPage> createState() => _ConversationPageState();
}

class _ConversationPageState() extends State<_ConversationPage> with AccountsSignal, NewDraft {
  late final _cursor = ListCursor()
    ..write = (() => writeNew(widget.accountId, (a, id) => openComposer(context, a, id)))
    ..reportProblem = () => reportProblemOver(context);

  void _escape() {
    if (!clearPostinoSelection()) widget.onClose();
  }

  @override
  Widget build(BuildContext context) => PostaShortcuts(
    cursor: _cursor,
    child: CallbackShortcuts(
      bindings: {const SingleActivator(LogicalKeyboardKey.escape): _escape},
      child: Focus(
        autofocus: true,
        child: Scaffold(
          body: postaConversationView(
            widget.accountId,
            widget.conversationId,
            alone: true,
            onBack: widget.onClose,
            onOpenDraft: (id) => openComposer(context, widget.accountId, id, from: widget.conversationId),
            cursor: _cursor,
          ),
        ),
      ),
    ),
  );
}
