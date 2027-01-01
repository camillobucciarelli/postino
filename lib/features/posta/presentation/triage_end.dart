import 'package:flutter/widgets.dart';

import '../../../design_system/design_system.dart';
import '../../../i18n/strings.g.dart';
import '../domain/triage_outcome.dart';
import '../domain/triage_session.dart';
import 'triage_outcome_view.dart';

/// The end of a Sessione di smistamento: the counts of [session], over [elapsed], and the
/// Regole [created]; or that there was nothing to do.
Widget triageEnd(
  BuildContext context,
  TriageSession session, {
  required Duration elapsed,
  required List<PostinoTriageCreated> created,
  required VoidCallback onDone,
}) {
  final t = context.t.smistamento;
  final counts = session.counts;
  final sorted = [
    for (final MapEntry(key: o, value: n) in counts.entries)
      if (o != TriageOutcome.skipped) n,
  ].fold(0, (a, b) => a + b);
  final minutes = elapsed.inMinutes;
  final empty = session.cards.isEmpty;
  return PostinoTriageSummary(
    title: empty ? t.emptyTitle : t.done,
    body: empty
        ? t.emptyBody
        : sorted == 0
        ? null
        : minutes > 1
        ? t.summaryTime(n: sorted, minutes: minutes)
        : t.summary(n: sorted),
    counts: [
      for (final MapEntry(key: o, value: n) in counts.entries)
        if (triageOutcomeView(t, o) case (:final icon, :final tone, :final label, spoken: _))
          (icon: icon, tone: tone, label: label, count: n),
    ],
    createdTitle: t.rule.listTitle,
    created: created,
    doneLabel: t.back,
    onDone: onDone,
  );
}
