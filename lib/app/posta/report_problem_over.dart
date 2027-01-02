import 'package:flutter/widgets.dart';

import '../report_problem.dart';
import 'open_composer.dart';

/// Segnala un problema (#117) from a page over the Posta (the Ricerca, a Sezione, a Conversazione on its own, the
/// Sessione di smistamento, [inSession]): the composer opens in the panel on desktop, else over [context]'s page, which
/// is still there after it, or in the Posta when the page is gone meanwhile. Completes when the composer over the page
/// is gone.
Future<void> reportProblemOver(BuildContext context, {bool inSession = false}) =>
    reportProblem(open: (accountId, messageId) => openComposer(context, accountId, messageId, inSession: inSession));
