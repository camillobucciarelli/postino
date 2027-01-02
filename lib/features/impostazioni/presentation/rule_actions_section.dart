import 'package:flutter/widgets.dart';

import '../../../core/domain/account.dart';
import '../../../core/domain/message.dart';
import '../../../core/domain/rules/rule_content.dart';
import '../../../core/domain/rules/rule_trait.dart';
import '../../../core/presentation/rules/rule_texts.dart';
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

  /// What the Provider cannot do: shown, switched off and explained; one chosen already can only be taken away.
  required final Set<RuleTraitKind> unsupported,
  required final String? error,
  required final ValueChanged<RuleContent> onChanged,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final t = context.t.regole;
    final c = choices;
    // There an Etichetta moves the message too, so one of the two is enough (#445).
    final texts = RuleTexts.of(context.t, account.provider);
    final folders = texts.folder != null;
    bool missing(RuleTraitKind kind, {required bool chosen}) => unsupported.contains(kind) && !chosen;
    String? why(RuleTraitKind kind, [String? otherwise]) =>
        unsupported.contains(kind) ? t.unsupportedAction : otherwise;
    ValueChanged<bool>? unlessDeleted(RuleTraitKind kind, RuleContent Function(bool) change, {required bool chosen}) =>
        c.delete || missing(kind, chosen: chosen) ? null : (v) => onChanged(change(v));
    return PostinoSettingsSection(
      title: t.then,
      children: [
        PostinoSettingsItem(
          key: const ValueKey('rule-label'),
          title: t.applyLabel,
          subtitle: switch ((c.labelId, why(RuleTraitKind.applyLabel))) {
            (final id?, final why?) => '${ruleLabelName(context.t, id, labels)} · $why',
            (final id?, null) => ruleLabelName(context.t, id, labels),
            (null, final why?) => why,
            (null, null) => t.noLabel,
          },
          onTap: c.delete || (folders && c.archive) || missing(RuleTraitKind.applyLabel, chosen: c.labelId != null)
              ? null
              : () async {
                  final choice = await chooseRuleLabel(context, account.id, c.labelId);
                  if (choice != null && context.mounted) onChanged(c.copyWith(labelId: () => choice.labelId));
                },
        ),
        PostinoSwitchRow(
          key: const ValueKey('rule-archive'),
          title: t.archive,
          description: why(RuleTraitKind.archive, texts.folder),
          value: c.archive,
          onChanged: folders && c.labelId != null
              ? null
              : unlessDeleted(RuleTraitKind.archive, (v) => c.copyWith(archive: v), chosen: c.archive),
        ),
        PostinoSwitchRow(
          key: const ValueKey('rule-star'),
          title: t.star,
          description: why(RuleTraitKind.star, texts.star),
          value: c.star,
          onChanged: unlessDeleted(RuleTraitKind.star, (v) => c.copyWith(star: v), chosen: c.star),
        ),
        PostinoSwitchRow(
          key: const ValueKey('rule-read'),
          title: t.markRead,
          description: why(RuleTraitKind.markRead),
          value: c.markRead,
          onChanged: unlessDeleted(RuleTraitKind.markRead, (v) => c.copyWith(markRead: v), chosen: c.markRead),
        ),
        PostinoSwitchRow(
          key: const ValueKey('rule-trash'),
          title: t.delete,
          description: why(RuleTraitKind.delete, t.deleteBody(account: account.name)),
          value: c.delete,
          onChanged: missing(RuleTraitKind.delete, chosen: c.delete) ? null : (v) => onChanged(c.copyWith(delete: v)),
        ),
        if (error case final e?) RuleSectionError(message: e),
      ],
    );
  }
}
