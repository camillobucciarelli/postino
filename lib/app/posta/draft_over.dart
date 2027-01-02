import 'dart:async';

import 'package:flutter/material.dart' show Scaffold; // ignore: deprecated_member_use
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:get_it/get_it.dart';

import '../../core/domain/platform_services.dart' show Clock;
import '../../design_system/design_system.dart';
import '../../features/composizione/presentation/composer_handle.dart';
import '../../features/posta/presentation/conversation_view.dart';
import '../../i18n/strings.g.dart';
import 'posta_views.dart';

/// Opens the composer of a Bozza as a page over the current one (the search, a Sezione) instead of replacing it
/// (#422): Invia pops back to the page it started from, with its Conversazione still open and the focus in it.
/// Annulla invio opens it again with [reopen]. [from]: the Conversazione it was started from. `sent` completes when the
/// composer is gone: true after Invia; `close` closes it, as Chiudi does, whatever is over it. [handle]: on desktop, its
/// link to the panel.
({Future<bool> sent, VoidCallback close}) openDraftOver(
  BuildContext context,
  String accountId,
  String messageId, {
  required Future<void> Function(String accountId, String messageId) reopen,
  String? from,
  ComposerHandle? handle,
}) {
  final navigator = Navigator.of(context);
  late final Route<bool> route;
  route = PageRouteBuilder<bool>(
    pageBuilder: (_, _, _) => HeroMode(
      enabled: false,
      // Esc closes it (ADR 0014), as PostinoListDetailLayout does for the composer in the Posta.
      child: CallbackShortcuts(
        bindings: {const SingleActivator(LogicalKeyboardKey.escape): navigator.pop},
        // The page holds the focus until the composer takes it, so the Esc reaches the binding.
        child: Focus(
          autofocus: true,
          child: Scaffold(
            body: SafeArea(
              child: postaComposerView(
                accountId,
                messageId,
                from: from,
                handle: handle,
                onClose: navigator.pop,
                onQueued: (accountId, messageId, until) {
                  // The preparation may outlast the composer (Chiudi meanwhile): only this very page goes.
                  if (route.isCurrent) {
                    navigator.pop(true);
                    if (from != null) _focusConversation(context);
                  } else if (route.isActive) {
                    navigator.removeRoute(route, true);
                  }
                  // The navigator's context: the page this was opened from may be gone by now.
                  showQueued(
                    navigator.context,
                    until,
                    onUndo: () =>
                        unawaited(reopenAsDraft(accountId, messageId, open: (a, id) => unawaited(reopen(a, id)))),
                  );
                },
              ),
            ),
          ),
        ),
      ),
    ),
  );
  return (
    sent: navigator.push(route).then((sent) => sent ?? false),
    close: () {
      if (route.isActive) navigator.removeRoute(route, false);
    },
  );
}

/// After Invia the focus goes back into the Conversazione of [page] the reply started from (ADR 0014), not to what
/// the page had before (its search field, a row). A new message goes back to just that.
void _focusConversation(BuildContext page) => WidgetsBinding.instance.addPostFrameCallback((_) {
  if (!page.mounted) return;
  final nodes = FocusScope.of(page).traversalDescendants;
  nodes.where((n) => n.context?.findAncestorWidgetOfExactType<ConversationView>() != null).firstOrNull?.requestFocus();
});

/// The Snackbar of Annulla invio, under the app's messenger: it outlives the composer going away.
void showQueued(BuildContext context, DateTime until, {required VoidCallback onUndo}) => PostinoSnackbar.show(
  context,
  message: context.t.composizione.queued,
  actionLabel: context.t.composizione.undo,
  until: until,
  now: GetIt.I<Clock>().now,
  onAction: onUndo,
);
