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
  if (panel.hosted && !(inSession && (page?.mounted ?? false))) {
    await panel.open(accountId, messageId, from: from);
    return false;
  }
  // One composer at a time: the page opens in the place of the panel.
  if (panel.hosted && !await panel.makeRoom()) return false;
  if (page != null && page.mounted) {
    final (:sent, :close) = openDraftOver(
      page,
      accountId,
      messageId,
      from: from,
      reopen: (a, id) => openComposer(page, a, id, from: from, inSession: inSession),
    );
    panel.closePage = close;
    try {
      return await sent;
    } finally {
      if (panel.closePage == close) panel.closePage = null;
    }
  }
  openDraftInPosta(accountId, messageId, from: from);
  return false;
}
