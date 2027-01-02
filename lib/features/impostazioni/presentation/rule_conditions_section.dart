import 'package:flutter/widgets.dart';

import '../../../core/domain/rules/rule_content.dart';
import '../../../core/domain/rules/rule_trait.dart';
import '../../../design_system/design_system.dart';
import '../../../i18n/strings.g.dart';
import 'rule_form_errors.dart';

/// «Quando arriva un messaggio»: the conditions of a Regola.
class const RuleConditionsSection({
  super.key,
  required final TextEditingController from,
  required final TextEditingController to,
  required final TextEditingController subject,
  required final RuleContent choices,

  /// What the Provider cannot tell: shown, switched off and explained; chosen already, it can only be taken away.
  required final Set<RuleTraitKind> unsupported,
  required final RuleFormErrors errors,
  required final ValueChanged<RuleContent> onChanged,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final t = context.t.regole;
    final noAttachment = unsupported.contains(RuleTraitKind.hasAttachment);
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
          description: noAttachment ? t.unsupportedCondition : null,
          value: choices.hasAttachment,
          onChanged: noAttachment && !choices.hasAttachment
              ? null
              : (v) => onChanged(choices.copyWith(hasAttachment: v)),
        ),
        if (errors.conditions case final e?) RuleSectionError(message: e),
      ],
    );
  }
}
