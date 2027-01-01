import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:get_it/get_it.dart';

import '../../../core/domain/mail_sync.dart';
import '../../../design_system/design_system.dart';
import '../../../i18n/strings.g.dart';

/// Svuota Cestino (#378) of the Account [accountId], read as [name]: asks first (the focus starts on Annulla), then
/// empties it on the Provider; false when not confirmed. How it went shows, and the screen reader hears it, also when
/// the Cestino was left meanwhile: it waits for an Annulla still on screen, which it never takes away.
Future<bool> emptyTrash(BuildContext context, {required String accountId, required String name}) async {
  final t = context.t;
  // The Navigator outlives the view.
  final app = Navigator.of(context).context;
  final confirmed = await showPostinoConfirmDialog(
    context,
    title: t.svuotaCestino.title(account: name),
    message: t.svuotaCestino.body,
    confirmLabel: t.svuotaCestino.confirm,
    cancelLabel: t.azioni.cancel,
  );
  if (!confirmed || !context.mounted) return false;
  unawaited(
    GetIt.I<MailSync>().emptyTrash(accountId).then((emptied) {
      if (!app.mounted) return;
      PostinoSnackbar.queue(
        app,
        message: emptied ? t.svuotaCestino.done : t.svuotaCestino.interrupted,
        actionLabel: t.azioni.dismiss,
        onAction: () {},
      );
    }),
  );
  return true;
}
