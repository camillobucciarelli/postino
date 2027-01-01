import 'package:flutter/widgets.dart';

import '../../../core/domain/account.dart';
import '../../../core/domain/message.dart';
import '../../../core/domain/rules/rule_content.dart';
import '../../../core/presentation/rules/rule_provider.dart';
import '../../../core/presentation/rules/rule_traits_text.dart';
import '../../../design_system/design_system.dart';

import '../../../i18n/strings.g.dart';

import 'rule_form_errors.dart';
import 'rule_label_dialog.dart';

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
    // There an Etichetta moves the message too, so one of the two is enough (#445).
    final folders = rulesOfOutlook(account.provider);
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
          onTap: c.delete || (folders && c.archive)
              ? null
              : () async {
                  final choice = await chooseRuleLabel(context, account.id, c.labelId);
                  if (choice != null && context.mounted) onChanged(c.copyWith(labelId: () => choice.labelId));
                },
        ),
        PostinoSwitchRow(
          key: const ValueKey('rule-archive'),
          title: t.archive,
          description: folders ? t.folderOutlook : null,
          value: c.archive,
          onChanged: folders && c.labelId != null ? null : unlessDeleted((v) => c.copyWith(archive: v)),
        ),
        PostinoSwitchRow(
          key: const ValueKey('rule-star'),
          title: t.star,
          description: folders ? t.starOutlook : null,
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
        if (error case final e?) RuleSectionError(message: e),
      ],
    );
  }
}
