import 'package:flutter/widgets.dart';

import '../report_problem.dart';
import 'draft_over.dart';
import 'posta_routes.dart' show openDraft;

/// Segnala un problema (#117) from a page over the Posta (the Ricerca, a Sezione, a Conversazione on its own, the
/// Sessione di smistamento): the composer opens over [context]'s page, which is still there after it, or in the Posta
/// when the page is gone meanwhile. Completes when the composer over the page is gone.
Future<void> reportProblemOver(BuildContext context) => reportProblem(
  open: (accountId, messageId) =>
      context.mounted ? openDraftOver(context, accountId, messageId) : openDraft(accountId, messageId),
);
