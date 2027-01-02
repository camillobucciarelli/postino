import 'package:flutter/widgets.dart';
import 'package:get_it/get_it.dart';

import 'composer_panel.dart';
import 'draft_over.dart';
import 'posta_routes.dart';

/// Opens the composer of a Bozza, from anywhere: the one place that decides where. On desktop in the panel over the
/// pages (#425, ADR 0027). On iOS and Android, as a page: over [page] when given and still there, else in the Posta.
/// The Sessione di smistamento ([inSession]) has it over its page everywhere: it waits for the outcome. [from]: the
/// Conversazione it was started from, where the focus goes back to. Completes, over a page, when the composer is gone:
/// true after Invia.
Future<bool> openComposer(
  BuildContext? page,
  String accountId,
  String messageId, {
  String? from,
  bool inSession = false,
}) async {
  final panel = GetIt.I<ComposerPanel>();
  if (!panel.hosted) {
    if (page != null && page.mounted) {
      return openDraftOver(page, accountId, messageId, from: from, reopen: _reopen(page, from, inSession)).sent;
    }
    openDraftInPosta(accountId, messageId, from: from);
    return false;
  }
  if (inSession && page != null && page.mounted) return _openInSession(panel, page, accountId, messageId, from);
  await panel.open(accountId, messageId, from: from);
  return false;
}

/// On desktop, over the page of the Sessione: in the place of the one in the panel, or of another over the Sessione.
Future<bool> _openInSession(
  ComposerPanel panel,
  BuildContext page,
  String accountId,
  String messageId,
  String? from,
) async {
  (PanelDraft, Future<bool>)? opened;
  await panel.openPage(
    accountId,
    messageId,
    from: from,
    show: (draft) {
      if (!page.mounted) return null;
      final (:sent, :close) = openDraftOver(
        page,
        accountId,
        messageId,
        from: from,
        handle: draft.handle,
        reopen: _reopen(page, from, true),
      );
      opened = (draft, sent);
      return close;
    },
  );
  if (opened case (final draft, final sent)?) {
    try {
      return await sent;
    } finally {
      panel.pageGone(draft);
    }
  }
  // The Sessione went away while the other Bozza was being saved.
  if (!page.mounted) await panel.open(accountId, messageId, from: from);
  return false;
}

/// Annulla invio: the same way in.
Future<void> Function(String, String) _reopen(BuildContext page, String? from, bool inSession) =>
    (accountId, messageId) => openComposer(page, accountId, messageId, from: from, inSession: inSession);
