import 'package:drift/drift.dart';

import '../../domain/message.dart';
import 'messages_dao.dart';
import 'messages_dao_visibility.dart';

/// What the notifications ask of the cached messages (#238, #413).
extension MessagesDaoNotifications on MessagesDao {
  /// Of [messageIds], those in cache still unread, each with its Etichette.
  Future<Map<String, List<String>>> unreadLabels(String accountId, Iterable<String> messageIds) async {
    final m = messages;
    final out = <String, List<String>>{};
    for (final chunk in _chunks(messageIds)) {
      final rows =
          await (selectOnly(m)
                ..addColumns([m.id, labelIds])
                ..where(m.accountId.equals(accountId) & m.id.isIn(chunk) & m.isRead.equals(false)))
              .get();
      for (final r in rows) {
        out[r.read(m.id)!] = r.read(labelIds)?.split('\n') ?? const [];
      }
    }
    return out;
  }

  /// The unread messages of the Account carrying one of [labels].
  Future<Set<String>> unreadWithLabels(String accountId, Set<String> labels) async {
    final m = messages;
    final l = messageLabels;
    final labelled = selectOnly(l)
      ..addColumns([l.messageId])
      ..where(l.accountId.equalsExp(m.accountId) & l.messageId.equalsExp(m.id) & l.labelId.isIn(labels));
    return {
      ...await (selectOnly(m)
            ..addColumns([m.id])
            ..where(m.accountId.equals(accountId) & m.isRead.equals(false) & existsQuery(labelled)))
          .map((r) => r.read(m.id)!)
          .get(),
    };
  }

  /// Whether the Account already holds the message with Message-ID [messageId] under some id, other than as its copy
  /// in Inviati or in the Bozze (mail to oneself arrives all the same).
  Future<bool> holdsMessageId(String accountId, String messageId) async {
    final m = messages;
    final l = messageLabels;
    final copy = selectOnly(l)
      ..addColumns([l.messageId])
      ..where(
        l.accountId.equalsExp(m.accountId) &
            l.messageId.equalsExp(m.id) &
            l.labelId.isIn(const [sentLabelId, draftLabelId]),
      );
    final query = selectOnly(m)
      ..addColumns([m.id])
      ..where(m.accountId.equals(accountId) & m.messageId.equals(messageId) & notExistsQuery(copy))
      ..limit(1);
    return (await query.get()).isNotEmpty;
  }

  /// Whether the unread of the Conversazione (what was notified) are in Spam and none where the other views show it.
  Future<bool> onlyInSpam(String accountId, String conversationId) async {
    Future<bool> shows(String view) async =>
        (await (selectOnly(messages)
                  ..addColumns([messages.id])
                  ..where(
                    messages.accountId.equals(accountId) &
                        messages.conversationId.equals(conversationId) &
                        messages.isRead.equals(false) &
                        inView(messages, Variable(view)),
                  )
                  ..limit(1))
                .get())
            .isNotEmpty;
    return !await shows(inboxLabelId) && await shows(spamLabelId);
  }

  /// The messages of the Conversazione [conversationId] in cache.
  Future<Set<String>> messagesOf(String accountId, String conversationId) async => {
    ...await (selectOnly(messages)
          ..addColumns([messages.id])
          ..where(messages.accountId.equals(accountId) & messages.conversationId.equals(conversationId)))
        .map((r) => r.read(messages.id)!)
        .get(),
  };
}

/// [ids] in lists SQLite's cap on bound variables accepts.
Iterable<List<String>> _chunks(Iterable<String> ids) sync* {
  final all = ids.toList();
  for (var i = 0; i < all.length; i += 500) {
    yield all.sublist(i, i + 500 > all.length ? all.length : i + 500);
  }
}
