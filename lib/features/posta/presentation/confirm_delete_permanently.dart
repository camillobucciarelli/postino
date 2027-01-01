import 'dart:async';

import 'package:flutter/widgets.dart';

import '../../../core/domain/mail_action.dart';
import '../../../design_system/design_system.dart';
import '../../../i18n/strings.g.dart';

/// Runs [run], which applies [action]: at once, or for Elimina definitivamente (#378), which nothing takes back, only
/// after the user confirmed it and with [context] still there. Every way to an Azione of the Cestino goes through here.
/// The focus starts on Annulla, and goes back to where it was when the dialog closes.
void whenConfirmed(BuildContext context, MailAction action, VoidCallback run) {
  if (action is! DeletePermanently) return run();
  final t = context.t.azioni;
  unawaited(
    showPostinoConfirmDialog(
      context,
      title: t.deletePermanentlyTitle,
      message: t.deletePermanentlyBody,
      confirmLabel: t.delete,
      cancelLabel: t.cancel,
    ).then((yes) => yes && context.mounted ? run() : null),
  );
}
