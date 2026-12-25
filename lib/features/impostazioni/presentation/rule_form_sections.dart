import 'package:flutter/widgets.dart';

import '../../../core/domain/account.dart';
import '../../../core/domain/message.dart';
import '../../../core/domain/rules/rule_content.dart';
import '../../../design_system/design_system.dart';
import '../../../i18n/strings.g.dart';
import 'rule_label_dialog.dart';
import 'rule_traits_text.dart';

/// Why the form of a Regola cannot be saved, by field and by section; null where it can.
typedef RuleFormErrors = ({String? from, String? to, String? subject, String? conditions, String? actions});

/// Nothing to say.
const RuleFormErrors noRuleErrors = (from: null, to: null, subject: null, conditions: null, actions: null);

/// «Quando arriva un messaggio»: the conditions of a Regola.
class const RuleConditionsSection({
  super.key,
  required final TextEditingController from,
  required final TextEditingController to,
  required final TextEditingController subject,
  required final RuleContent choices,
  required final RuleFormErrors errors,
  required final ValueChanged<RuleContent> onChanged,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final t = context.t.regole;
    return PostinoSettingsSection(
      title: t.when,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(PostinoSpacing.s4, 0, PostinoSpacing.s4, PostinoSpacing.s2),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: PostinoSpacing.s4,
            children: [
              PostinoSelectable(
                child: Text(t.whenBody, style: PostinoText.preview.copyWith(color: context.pc.inkMuted)),
              ),
              PostinoTextField(
                key: const ValueKey('rule-from'),
                label: t.from,
                helper: t.fromHelp,
                controller: from,
                error: errors.from,
                keyboardType: TextInputType.emailAddress,
              ),
              PostinoTextField(
                key: const ValueKey('rule-to'),
                label: t.to,
                helper: t.toHelp,
                controller: to,
                error: errors.to,
                keyboardType: TextInputType.emailAddress,
              ),
              PostinoTextField(
                key: const ValueKey('rule-subject'),
                label: t.subject,
                helper: t.subjectHelp,
                controller: subject,
                error: errors.subject,
              ),
            ],
          ),
        ),
        PostinoSwitchRow(
          key: const ValueKey('rule-attachment'),
          title: t.hasAttachment,
          value: choices.hasAttachment,
          onChanged: (v) => onChanged(choices.copyWith(hasAttachment: v)),
        ),
        if (errors.conditions case final e?) _SectionError(e),
      ],
    );
  }
}

/// «Allora»: the Azioni of a Regola. «Elimina» switches the others off.
class const RuleActionsSection({
  super.key,
  required final Account account,
  required final List<Label> labels,
  required final RuleContent choices,
  required final String? error,
  required final ValueChanged<RuleContent> onChanged,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final t = context.t.regole;
    final c = choices;
    ValueChanged<bool>? unlessDeleted(RuleContent Function(bool) change) =>
        c.delete ? null : (v) => onChanged(change(v));
    return PostinoSettingsSection(
      title: t.then,
      children: [
        PostinoSettingsItem(
          key: const ValueKey('rule-label'),
          title: t.applyLabel,
          subtitle: switch (c.labelId) {
            final id? => ruleLabelName(context.t, id, labels),
            null => t.noLabel,
          },
          onTap: c.delete
              ? null
              : () async {
                  final choice = await chooseRuleLabel(context, account.id, c.labelId);
                  if (choice != null && context.mounted) onChanged(c.copyWith(labelId: () => choice.labelId));
                },
        ),
        PostinoSwitchRow(
          key: const ValueKey('rule-archive'),
          title: t.archive,
          value: c.archive,
          onChanged: unlessDeleted((v) => c.copyWith(archive: v)),
        ),
        PostinoSwitchRow(
          key: const ValueKey('rule-star'),
          title: t.star,
          value: c.star,
          onChanged: unlessDeleted((v) => c.copyWith(star: v)),
        ),
        PostinoSwitchRow(
          key: const ValueKey('rule-read'),
          title: t.markRead,
          value: c.markRead,
          onChanged: unlessDeleted((v) => c.copyWith(markRead: v)),
        ),
        PostinoSwitchRow(
          key: const ValueKey('rule-trash'),
          title: t.delete,
          description: t.deleteBody(account: account.name),
          value: c.delete,
          onChanged: (v) => onChanged(c.copyWith(delete: v)),
        ),
        if (error case final e?) _SectionError(e),
      ],
    );
  }
}

/// What a section lacks, announced by the screen reader.
class const _SectionError(final String message) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(PostinoSpacing.s4, PostinoSpacing.s2, PostinoSpacing.s4, 0),
    child: Semantics(
      container: true,
      liveRegion: true,
      child: PostinoSelectable(
        child: Text(message, style: PostinoText.caption.copyWith(color: context.pc.danger)),
      ),
    ),
  );
}
