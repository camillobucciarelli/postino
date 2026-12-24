import 'package:get_it/get_it.dart';

import '../../../core/domain/account.dart';
import '../../../core/domain/inbox_repository.dart';
import '../../../core/domain/mail_action.dart';
import '../../../core/domain/mail_sync.dart';
import '../../../core/domain/message.dart';

/// The messages of the Conversazione here now; with [view], only those it shows.
Future<List<Message>> messagesOf(String accountId, String conversationId, {String? view}) async => [
  for (final m in await GetIt.I<InboxRepository>().watchConversation(accountId, conversationId, view: view).first)
    m.message,
];

/// [was], one of [before], as it is among [now]; null when it is gone. A Provider with folders gives a moved message a
/// new id: the Message-ID stays, but another of [before] may share it (the copy in Inviati of a mail to oneself).
Message? messageNow(Message was, List<Message> now, {required List<Message> before}) =>
    now.where((m) => m.id == was.id).firstOrNull ??
    now.where((m) => m.messageId == was.messageId && !before.any((b) => b.id == m.id)).firstOrNull;

/// The ids of the Etichette of the user in the Account.
Future<Set<String>> ownLabels(String accountId) async => {
  for (final l in await GetIt.I<InboxRepository>().watchLabels(accountId).first) l.id,
};

/// The end of an Annulla that came after the Provider had moved the messages of [account], one with folders: there
/// the opposite Azione only knows the posta in arrivo and the archive, so those of [before] that were elsewhere (a
/// reply in Inviati, a message in a folder) go back to their folder. It syncs first, as a moved message is here with
/// its new place only then; offline nothing had moved, and the queue has already taken the Azione back.
Future<void> backToFolders(Account account, String conversationId, List<Message> before) async {
  final away = [
    for (final m in before)
      if (!m.labelIds.contains(inboxLabelId)) m,
  ];
  final sync = GetIt.I<MailSync>();
  if (!account.provider.labelsAreFolders || away.isEmpty || !await sync.refresh()) return;
  final folders = {...await ownLabels(account.id), sentLabelId, draftLabelId};
  final now = await messagesOf(account.id, conversationId);
  for (final was in away) {
    final home = was.labelIds.where(folders.contains).firstOrNull;
    final m = messageNow(was, now, before: before);
    if (home == null || m == null || m.labelIds.contains(home)) continue;
    await sync.act(account.id, [m.id], ApplyLabel(home));
  }
}
