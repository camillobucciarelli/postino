import 'dart:async';

import 'package:flutter/material.dart' show Scaffold; // ignore: deprecated_member_use
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:get_it/get_it.dart';

import '../../core/domain/platform_services.dart' show Clock;
import '../../design_system/design_system.dart';
import '../../features/posta/presentation/conversation_view.dart';
import '../../i18n/strings.g.dart';
import 'posta_routes.dart' show openDraft;
import 'posta_views.dart';

/// Opens the composer of a Bozza as a page over the current one (the search, a Sezione) instead of replacing it
/// (#422): Invia pops back to the page it started from, with its Conversazione still open and the focus in it.
/// Annulla invio reopens it the same way, or in the Posta when that page is gone. [from]: the Conversazione it was
/// started from. Completes when the composer is gone: true after Invia.
Future<bool> openDraftOver(BuildContext context, String accountId, String messageId, {String? from}) async {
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
                    onUndo: () => unawaited(
                      reopenAsDraft(
                        accountId,
                        messageId,
                        open: (a, id) => context.mounted
                            ? unawaited(openDraftOver(context, a, id, from: from))
                            : openDraft(a, id, from: from),
                      ),
                    ),
                  );
                },
              ),
            ),
          ),
        ),
      ),
    ),
  );
  return await navigator.push(route) ?? false;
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
