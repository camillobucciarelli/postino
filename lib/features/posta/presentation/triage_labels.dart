import 'dart:async';

import 'package:get_it/get_it.dart';

import '../../../core/domain/account.dart';
import '../../../core/domain/mail_action.dart';
import '../../../core/domain/mail_sync.dart';
import '../../../core/domain/message.dart';
import '../domain/conversation_label_intents.dart';
import 'triage_messages.dart';

/// Whether the Etichette ([own], those of the user) of the messages in both changed from [before] to [after]: a
/// message that came meanwhile (the picker fetches the older ones), or that a label of the system left, is no change.
bool labelsChanged(List<Message> before, List<Message> after, {required Set<String> own}) => before.any((was) {
  final m = messageNow(was, after, before: before);
  return m != null && own.any((l) => was.labelIds.contains(l) != m.labelIds.contains(l));
});

/// Annulla of the Etichette changed on a Conversazione of the Sessione: from what its messages have now back to
/// [before]. An Etichetta just put on by a Provider with folders may still be held: then it never leaves the device.
Future<void> undoLabels(Account account, String conversationId, List<Message> before) async {
  final accountId = account.id;
  GetIt.I<ConversationLabelIntents>().forgetAll((accountId: accountId, conversationId: conversationId));
  final sync = GetIt.I<MailSync>();
  final own = await ownLabels(accountId);
  final now = await messagesOf(accountId, conversationId);
  final known = {for (final b in before) ?messageNow(b, now, before: before)?.id: b};
  // An older message fetched meanwhile got what was chosen too: off with what none had.
  final had = {for (final b in before) ...b.labelIds};
  final done = <Future<void>>[];
  for (final m in now) {
    final was = known[m.id]?.labelIds;
    for (final l in m.labelIds.where((l) => own.contains(l) && !(was ?? had).contains(l))) {
      if (!await sync.cancelAction(accountId, [m.id], ApplyLabel(l))) {
        done.add(sync.act(accountId, [m.id], RemoveLabel(l)));
      }
    }
    for (final l in (was ?? const <String>[]).where((l) => own.contains(l) && !m.labelIds.contains(l))) {
      done.add(sync.act(accountId, [m.id], ApplyLabel(l)));
    }
  }
  if (done.isNotEmpty) unawaited(Future.wait(done).then((_) => backToFolders(account, conversationId, before)));
}
