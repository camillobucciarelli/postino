import 'dart:async';

// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:signals_flutter/signals_flutter.dart';

import '../../../core/domain/account.dart';
import '../../../core/domain/message.dart' show inboxLabelId, newMessageId;
import '../../../core/presentation/accounts_signal.dart';
import '../../../design_system/design_system.dart';
import '../../../i18n/strings.g.dart';
import '../domain/inbox_sections.dart';
import 'conversation_view.dart';
import 'list_items.dart';
import 'message_list.dart';
import 'posta_shortcuts.dart';
import 'refresh_mail.dart';

/// «Mostra tutti» (#366): every Conversazione of one [section] of the posta in arrivo, of [accountId] or of the
/// Posta unificata (null), with the same focus rule and row actions as the list it is opened from.
/// A Conversazione opens beside the list, or over it on a narrow window, and back returns to the list.
/// Esc, with nothing open, and Indietro leave ([onBack]); [onOpenDraft] opens the composer of a Bozza, a new one for
/// `c`. The page shortcuts work as on the Posta: `/` ([onSearch], in the scope of the screen) and Cmd/Ctrl+R.
class const InboxSectionScreen({
  super.key,
  required final InboxSection section,
  required final VoidCallback onBack,
  required final void Function(String accountId, String messageId, {String? from}) onOpenDraft,
  required final VoidCallback onSearch,
  final String? accountId,
}) extends StatefulWidget {
  @override
  State<InboxSectionScreen> createState() => _InboxSectionScreenState();
}

class _InboxSectionScreenState() extends State<InboxSectionScreen> with AccountsSignal {
  final _cursor = ListCursor();

  @override
  void initState() {
    super.initState();
    _cursor
      ..write = _write
      ..search = widget.onSearch
      ..refresh = () => unawaited(refreshMail(context));
  }

  /// `c`: a new Bozza from the Account of the screen, else (Posta unificata) the first by position, as «Scrivi».
  void _write() {
    final all = accounts.value.value ?? const <Account>[];
    final a = all.where((a) => a.id == widget.accountId).firstOrNull ?? all.firstOrNull;
    if (a != null) widget.onOpenDraft(a.id, newMessageId(a.address));
  }

  /// (account, conversation) open beside the list.
  (String, String)? _open;

  void _close() => setState(() => _open = null);

  /// The Account's name, or all of them.
  String _scopeName(BuildContext context) {
    final id = widget.accountId;
    if (id == null) return context.t.sezioni.scopeAll;
    return accounts.value.value?.where((a) => a.id == id).firstOrNull?.name ?? '';
  }

  // The system's Indietro (ADR 0024) goes through PostinoListDetailLayout: a selection first, then the open
  // Conversazione; with nothing open the route pops.
  @override
  Widget build(BuildContext context) => SignalBuilder(
    builder: (context) => PostaShortcuts(
      cursor: _cursor,
      child: CallbackShortcuts(
        // Esc leaves only with nothing open: with a Conversazione the list-detail layout closes it on the same key
        // first, so what counts is what was open when the key came (this build's), not the state after it.
        bindings: {const SingleActivator(LogicalKeyboardKey.escape): _open == null ? widget.onBack : () {}},
        // As a PostinoDetailPage: the focus starts in the screen, so Esc reaches it.
        child: Focus(
          autofocus: true,
          child: Scaffold(
            body: PostinoListDetailLayout(
              list: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  PostinoAppBar(
                    title: sectionTitle(context.t, widget.section),
                    subtitle: _scopeName(context),
                    onBack: widget.onBack,
                  ),
                  Expanded(
                    child: PostinoBelowBar(
                      child: MessageList(
                        watch: (r) {
                          final id = widget.accountId;
                          return id == null ? r.watchUnifiedInbox() : r.watchMessages(id, inboxLabelId);
                        },
                        section: widget.section,
                        showAccount: widget.accountId == null,
                        selected: _open,
                        cursor: _cursor,
                        onOpen: (a, c) => setState(() => _open = (a, c)),
                      ),
                    ),
                  ),
                ],
              ),
              detail: _open == null
                  ? null
                  : ConversationView(
                      key: ValueKey('section-${_open!.$1}/${_open!.$2}'),
                      accountId: _open!.$1,
                      conversationId: _open!.$2,
                      onBack: _close,
                      onOpenDraft: (id) => widget.onOpenDraft(_open!.$1, id, from: _open!.$2),
                      cursor: _cursor,
                    ),
              detailKey: _open,
              empty: PostinoEmptyState(
                title: context.t.conversazione.selectTitle,
                body: context.t.conversazione.selectBody,
                icon: PostinoIcons.inbox,
              ),
              onClose: _close,
              resizeLabel: context.t.listWidth.label,
              resizeValueLabel: (w) => context.t.listWidth.value(px: w.round()),
            ),
          ),
        ),
      ),
    ),
  );
}
