import 'package:flutter/widgets.dart';

import '../../../design_system/design_system.dart';
import '../../../i18n/strings.g.dart';
import '../domain/triage_session.dart';

/// The end of a Sessione di smistamento: the counts of [session], over [elapsed]; or that there was nothing to do.
Widget triageEnd(
  BuildContext context,
  TriageSession session, {
  required Duration elapsed,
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
        (icon: _icon(o), tone: _tone(o), label: triageOutcomeLabel(t, o), count: n),
    ],
    doneLabel: t.back,
    onDone: onDone,
  );
}

/// The name of [outcome] in the summary.
String triageOutcomeLabel(Translations$smistamento$it t, TriageOutcome outcome) => switch (outcome) {
  TriageOutcome.archived => t.outcomes.archived,
  TriageOutcome.read => t.outcomes.read,
  TriageOutcome.starred => t.outcomes.starred,
  TriageOutcome.unstarred => t.outcomes.unstarred,
  TriageOutcome.labelled => t.outcomes.labelled,
  TriageOutcome.deleted => t.outcomes.deleted,
  TriageOutcome.replied => t.outcomes.replied,
  TriageOutcome.skipped => t.outcomes.skipped,
};

/// What the screen reader hears once [outcome] is done.
String triageOutcomeSpoken(Translations$smistamento$it t, TriageOutcome outcome) => switch (outcome) {
  TriageOutcome.archived => t.announce.archived,
  TriageOutcome.read => t.announce.read,
  TriageOutcome.starred => t.announce.starred,
  TriageOutcome.unstarred => t.announce.unstarred,
  TriageOutcome.labelled => t.announce.labelled,
  TriageOutcome.deleted => t.announce.deleted,
  TriageOutcome.replied => t.announce.replied,
  TriageOutcome.skipped => t.announce.skipped,
};

PostinoIconData _icon(TriageOutcome outcome) => switch (outcome) {
  TriageOutcome.archived => PostinoIcons.archive,
  TriageOutcome.read => PostinoIcons.mailOpen,
  TriageOutcome.starred || TriageOutcome.unstarred => PostinoIcons.star,
  TriageOutcome.labelled => PostinoIcons.tag,
  TriageOutcome.deleted => PostinoIcons.trash,
  TriageOutcome.replied => PostinoIcons.reply,
  TriageOutcome.skipped => PostinoIcons.arrowRight,
};

PostinoSwipeTone? _tone(TriageOutcome outcome) => switch (outcome) {
  TriageOutcome.archived => PostinoSwipeTone.archive,
  TriageOutcome.read => PostinoSwipeTone.read,
  TriageOutcome.starred || TriageOutcome.unstarred => PostinoSwipeTone.star,
  TriageOutcome.labelled => PostinoSwipeTone.label,
  TriageOutcome.deleted => PostinoSwipeTone.delete,
  TriageOutcome.replied || TriageOutcome.skipped => null,
};
