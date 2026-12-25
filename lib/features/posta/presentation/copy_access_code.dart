import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:get_it/get_it.dart';

import '../../../core/domain/access_code.dart';
import '../../../core/domain/copy_access_code_use_case.dart';
import '../../../core/domain/inbox_repository.dart';
import '../../../core/domain/mail_action.dart';
import '../../../core/domain/mail_sync.dart';
import '../../../core/domain/message.dart';
import '../../../design_system/design_system.dart';
import '../../../i18n/strings.g.dart';
import 'act_on_conversation.dart';

/// The messages whose code is being copied, by Account and id, until their deletion is stored.
final _copying = <(String, String)>{};

/// Copies the Codice di accesso [code] (#466) and, as the Impostazioni say, moves its message alone to the Cestino
/// behind «Annulla»; completes true when it did. A snackbar says what happened, also that the copy failed: the
/// message stays then. A second tap meanwhile does nothing: deleted twice, Annulla would not bring the message back.
Future<bool> copyAccessCode(
  BuildContext context, {
  required String accountId,
  required String messageId,
  required AccessCode code,
}) async {
  final key = (accountId, messageId);
  if (!_copying.add(key)) return false;
  Future<void> queued = Future.value();
  try {
    // Deleted already, on a screen that has not caught up yet.
    final message = await GetIt.I<InboxRepository>().watchMessage(accountId, messageId).first;
    if (message == null || message.labelIds.contains(trashLabelId)) return false;
    final copied = await GetIt.I<CopyAccessCodeUseCase>().copy(code);
    final deletes = copied == CodeCopied.deleteMessage;
    final sync = GetIt.I<MailSync>();
    final ids = [messageId];
    if (!context.mounted) {
      // Its page closed meanwhile: no Annulla to show, the message is in the Cestino.
      if (deletes) await sync.act(accountId, ids, const Delete());
      return deletes;
    }
    final t = context.t.codice;
    if (deletes) {
      queued = sync.act(accountId, ids, const Delete(), hold: PostinoMotion.undoWindow);
      offerUndo(context, accountId, ids, const Delete(), message: t.copiedAndDeleted, queued: queued);
      return true;
    }
    PostinoSnackbar.show(
      context,
      message: copied == CodeCopied.failed ? t.failed : t.copied,
      actionLabel: t.dismiss,
      onAction: () {},
    );
    return false;
  } finally {
    unawaited(queued.whenComplete(() => _copying.remove(key)));
  }
}

/// What copying [code] does, as a screen reader says it: with the deletion when the Impostazioni have it on.
String copyCodeLabel(BuildContext context, AccessCode code, {required bool deletes}) {
  final t = context.t.codice;
  return deletes ? t.copyAndDeleteLabel(code: code.spelled) : t.copyLabel(code: code.spelled);
}
