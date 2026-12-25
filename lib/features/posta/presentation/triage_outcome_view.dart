import '../../../design_system/design_system.dart';
import '../../../i18n/strings.g.dart';
import '../domain/triage_session.dart';

/// How a [TriageOutcome] shows: its icon and tone, its `label` in the summary, and what the screen reader hears once
/// it is done (`spoken`).
typedef TriageOutcomeView = ({PostinoIconData icon, PostinoSwipeTone? tone, String label, String spoken});

/// The [TriageOutcomeView] of [outcome].
TriageOutcomeView triageOutcomeView(Translations$smistamento$it t, TriageOutcome outcome) {
  final (names, spoken) = (t.outcomes, t.announce);
  return switch (outcome) {
    TriageOutcome.archived => (
      icon: PostinoIcons.archive,
      tone: PostinoSwipeTone.archive,
      label: names.archived,
      spoken: spoken.archived,
    ),
    TriageOutcome.read => (
      icon: PostinoIcons.mailOpen,
      tone: PostinoSwipeTone.read,
      label: names.read,
      spoken: spoken.read,
    ),
    TriageOutcome.starred => (
      icon: PostinoIcons.star,
      tone: PostinoSwipeTone.star,
      label: names.starred,
      spoken: spoken.starred,
    ),
    TriageOutcome.unstarred => (
      icon: PostinoIcons.star,
      tone: PostinoSwipeTone.star,
      label: names.unstarred,
      spoken: spoken.unstarred,
    ),
    TriageOutcome.labelled => (
      icon: PostinoIcons.tag,
      tone: PostinoSwipeTone.label,
      label: names.labelled,
      spoken: spoken.labelled,
    ),
    TriageOutcome.deleted => (
      icon: PostinoIcons.trash,
      tone: PostinoSwipeTone.delete,
      label: names.deleted,
      spoken: spoken.deleted,
    ),
    TriageOutcome.snoozed => (
      icon: PostinoIcons.clock,
      tone: PostinoSwipeTone.snooze,
      label: names.snoozed,
      spoken: spoken.snoozed,
    ),
    TriageOutcome.replied => (icon: PostinoIcons.reply, tone: null, label: names.replied, spoken: spoken.replied),
    TriageOutcome.skipped => (icon: PostinoIcons.arrowRight, tone: null, label: names.skipped, spoken: spoken.skipped),
  };
}
