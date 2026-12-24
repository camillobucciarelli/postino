import 'package:flutter/foundation.dart' show setEquals;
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

/// Those of [before] still here, by id, as they are among [now], each a message of its own. A Provider with folders
/// gives a moved message a new id: the Message-ID stays, but another may share it (the copy in Inviati of a mail to
/// oneself), so the one in the same place goes first.
Map<String, Message> messagesNow(List<Message> before, List<Message> now) {
  final left = {for (final m in now) m.id: m};
  final found = <String, Message>{};
  for (final same in <bool Function(Message was, Message m)>[
    (was, m) => m.id == was.id,
    (was, m) => m.messageId == was.messageId && setEquals(m.labelIds.toSet(), was.labelIds.toSet()),
    (was, m) => m.messageId == was.messageId && _inInbox(m) == _inInbox(was),
    (was, m) => m.messageId == was.messageId,
  ]) {
    for (final was in before) {
      if (found.containsKey(was.id)) continue;
      final m = left.values.where((m) => same(was, m)).firstOrNull;
      if (m != null) found[was.id] = left.remove(m.id)!;
    }
  }
  return found;
}

bool _inInbox(Message m) => m.labelIds.contains(inboxLabelId);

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
      if (!_inInbox(m)) m,
  ];
  final sync = GetIt.I<MailSync>();
  if (!account.provider.labelsAreFolders || away.isEmpty || !await sync.refresh()) return;
  final folders = {...await ownLabels(account.id), sentLabelId, draftLabelId};
  final now = messagesNow(before, await messagesOf(account.id, conversationId));
  for (final was in away) {
    final home = was.labelIds.where(folders.contains).firstOrNull;
    final m = now[was.id];
    // In the Cestino: deleted again meanwhile.
    if (home == null || m == null || m.labelIds.contains(home) || m.labelIds.contains(trashLabelId)) continue;
    await sync.act(account.id, [m.id], ApplyLabel(home));
  }
}
