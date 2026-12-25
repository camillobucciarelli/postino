import 'package:flutter/widgets.dart';

import '../../../design_system/design_system.dart';
import '../../../i18n/strings.g.dart';

/// «Applicare a 37 messaggi?» (#444), before a Regola touches the mail already in the posta in arrivo of [account]: true to
/// apply its [actions], false for the new messages only, null (Esc) back to the form. The focus starts on the answer
/// that touches nothing.
Future<bool?> confirmApplyRule(
  BuildContext context, {
  required String account,
  required int count,
  required String actions,
}) {
  final t = context.t.regole;
  return showPostinoDialog<bool>(
    context,
    title: t.applyTitle(n: count),
    child: Builder(
      builder: (context) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: PostinoSpacing.s4,
        children: [
          PostinoSelectable(
            child: Text(
              t.applyBody(account: account, actions: actions),
              style: PostinoText.preview.copyWith(color: context.pc.ink),
            ),
          ),
          PostinoDialogActions(
            children: [
              PostinoButton(
                key: const ValueKey('rule-apply-new'),
                label: t.applyOnlyNew,
                variant: PostinoButtonVariant.ghost,
                autofocus: true,
                onPressed: () => Navigator.of(context).pop(false),
              ),
              PostinoButton(
                key: const ValueKey('rule-apply-all'),
                label: t.applyConfirm(n: count),
                onPressed: () => Navigator.of(context).pop(true),
              ),
            ],
          ),
        ],
      ),
    ),
  );
}
