import 'package:flutter/widgets.dart';

import '../../../design_system/design_system.dart';
import '../../../i18n/strings.g.dart';

/// Asks before Elimina definitivamente (#378), which nothing takes back: true once confirmed, and only then may the
/// Azione go. The focus starts on Annulla, and goes back to where it was when the dialog closes.
Future<bool> confirmDeletePermanently(BuildContext context) {
  final t = context.t.azioni;
  return showPostinoConfirmDialog(
    context,
    title: t.deletePermanentlyTitle,
    message: t.deletePermanentlyBody,
    confirmLabel: t.delete,
    cancelLabel: t.cancel,
  );
}
