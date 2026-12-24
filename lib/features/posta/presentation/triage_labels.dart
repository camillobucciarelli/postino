import 'dart:async';

import 'package:get_it/get_it.dart';

import '../../../core/domain/account.dart';
import '../../../core/domain/mail_action.dart';
import '../../../core/domain/mail_sync.dart';
import '../../../core/domain/message.dart';
import '../domain/conversation_label_intents.dart';
import 'triage_messages.dart';

/// The messages of the Conversazione as they were when `ConversationLabelIntents.track` began: those of [here], and
/// the ones that came meanwhile (the picker fetches the older ones) and got the choice too.
List<Message> labelledFrom(String accountId, String conversationId, List<Message> here) {
  final ids = {for (final m in here) m.id};
  return [
    ...here,
    for (final m in GetIt.I<ConversationLabelIntents>().tracked((accountId: accountId, conversationId: conversationId)))
      if (!ids.contains(m.id)) m,
  ];
}

/// Whether the Etichette ([own], those of the user) of the messages in both changed from [before] to [after]: a
/// message that only came meanwhile, or that a label of the system left, is no change.
bool labelsChanged(List<Message> before, List<Message> after, {required Set<String> own}) {
  final now = messagesNow(before, after);
  return before.any((was) {
    final m = now[was.id];
    return m != null && own.any((l) => was.labelIds.contains(l) != m.labelIds.contains(l));
  });
}

/// Annulla of the Etichette changed on a Conversazione of the Sessione: [labelledFrom] back to what they had. An
/// Etichetta just put on by a Provider with folders may still be held: then it never leaves the device.
Future<bool> undoLabels(Account account, String conversationId, List<Message> here) async {
  final accountId = account.id;
  final before = labelledFrom(accountId, conversationId, here);
  GetIt.I<ConversationLabelIntents>().forgetAll((accountId: accountId, conversationId: conversationId));
  final sync = GetIt.I<MailSync>();
  final own = await ownLabels(accountId);
  final now = messagesNow(before, await messagesOf(accountId, conversationId));
  for (final was in before) {
    final m = now[was.id];
    if (m == null) continue;
    for (final l in own.where((l) => m.labelIds.contains(l) && !was.labelIds.contains(l))) {
      if (!await sync.cancelAction(accountId, [m.id], ApplyLabel(l))) {
        await sync.act(accountId, [m.id], RemoveLabel(l), replay: false);
      }
    }
    for (final l in own.where((l) => !m.labelIds.contains(l) && was.labelIds.contains(l))) {
      await sync.act(accountId, [m.id], ApplyLabel(l), replay: false);
    }
  }
  unawaited(sync.replayActions(accountId).then((_) => backToFolders(account, conversationId, before)));
  return true;
}
