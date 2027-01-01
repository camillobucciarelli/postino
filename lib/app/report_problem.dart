import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:get_it/get_it.dart';

import '../features/segnalazione/domain/report_problem_use_case.dart';
import '../i18n/strings.g.dart';
import 'posta/posta_routes.dart' show openDraft;

bool _running = false;

/// Segnala un problema (#117): the Bozza to the author opens in the composer, or, without an Account, the system
/// share sheet opens on the log. Nothing is sent by itself. A report already starting ignores the call (a held key
/// repeats). A failure (log unreadable, share refused) is dropped. [open] opens the Bozza, by default in the Posta.
/// Completes with it: over a page, once the composer is gone.
// ponytail: a failure shows nothing; a Snackbar if reports ever fail in practice.
Future<void> reportProblem({FutureOr<void> Function(String accountId, String messageId) open = openDraft}) async {
  if (_running) return;
  _running = true;
  final draft = await _prepare();
  _running = false;
  if (draft != null) await open(draft.$1, draft.$2);
}

Future<(String, String)?> _prepare() async {
  final s = t.segnalazione;
  try {
    return await GetIt.I<ReportProblemUseCase>().start(subject: s.subject, intro: s.intro);
  } on Object catch (e) {
    debugPrint('[segnalazione] $e');
    return null;
  }
}
