import 'package:flutter/widgets.dart';

import '../../../design_system/design_system.dart';
import '../../../i18n/strings.g.dart';
import '../../domain/result.dart';

/// Before a save makes the server run the Regole of Postino (Sieve, ADR 0010): what changes there. True to go on;
/// Annulla and Esc write nothing.
Future<bool> confirmRulesSave(BuildContext context, RulesConfirmFailure needed) {
  final t = context.t.regole;
  return needed.foreign
      ? _confirmScript(context, t.confirmSave)
      : showPostinoConfirmDialog(
          context,
          title: t.restartTitle,
          message: t.restartBody,
          confirmLabel: t.restartSave,
          cancelLabel: t.cancel,
        );
}

/// Before «Riattiva» adds the call to the active script of someone else.
Future<bool> confirmRulesActivation(BuildContext context) => _confirmScript(context, context.t.regole.confirmActivate);

Future<bool> _confirmScript(BuildContext context, String confirmLabel) {
  final t = context.t.regole;
  return showPostinoConfirmDialog(
    context,
    title: t.confirmTitle,
    message: t.confirmBody,
    confirmLabel: confirmLabel,
    cancelLabel: t.cancel,
  );
}
