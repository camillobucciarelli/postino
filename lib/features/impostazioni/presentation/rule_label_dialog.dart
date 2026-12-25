import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:get_it/get_it.dart';
import 'package:signals_flutter/signals_flutter.dart';

import '../../../core/domain/inbox_repository.dart';
import '../../../core/domain/message.dart';
import '../../../design_system/design_system.dart';
import '../../../i18n/strings.g.dart';
import 'create_label_dialog.dart';

/// The answer of [chooseRuleLabel]: an Etichetta, or null for «Nessuna».
typedef RuleLabelChoice = ({String? labelId});

/// Asks for the one Etichetta a Regola applies, [current] ticked; null when the user backs out.
Future<RuleLabelChoice?> chooseRuleLabel(BuildContext context, String accountId, String? current) =>
    showPostinoDialog<RuleLabelChoice>(
      context,
      title: context.t.regole.chooseLabel,
      child: _RuleLabels(accountId: accountId, current: current),
    );

class const _RuleLabels({required final String accountId, required final String? current}) extends StatefulWidget {
  @override
  State<_RuleLabels> createState() => _RuleLabelsState();
}

class _RuleLabelsState() extends State<_RuleLabels> {
  late final _labels = streamSignal(() => GetIt.I<InboxRepository>().watchLabels(widget.accountId));

  @override
  void dispose() {
    _labels.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => SignalBuilder(
    builder: (context) {
      final t = context.t.regole;
      final all = _labels.value.value ?? const <Label>[];
      void pick(String? id) => Navigator.of(context).pop<RuleLabelChoice>((labelId: id));
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: PostinoSpacing.s4,
        children: [
          Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              PostinoCheckboxTile(
                key: const ValueKey('rule-label-none'),
                label: t.noLabel,
                value: widget.current == null,
                exclusive: true,
                onChanged: (_) => pick(null),
              ),
              for (final l in all)
                if (l.kind == LabelKind.etichetta)
                  PostinoCheckboxTile(
                    key: ValueKey('rule-label-${l.id}'),
                    label: l.name,
                    value: l.id == widget.current,
                    exclusive: true,
                    onChanged: (_) => pick(l.id),
                  ),
            ],
          ),
          PostinoDialogActions(
            children: [
              PostinoButton(
                label: t.createLabel,
                variant: PostinoButtonVariant.ghost,
                onPressed: () =>
                    unawaited(showCreateLabelDialog(context, widget.accountId, [for (final l in all) l.name])),
              ),
              PostinoButton(
                label: t.cancel,
                variant: PostinoButtonVariant.ghost,
                onPressed: () => Navigator.of(context).pop(),
              ),
            ],
          ),
        ],
      );
    },
  );
}
