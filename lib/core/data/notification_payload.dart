import 'dart:convert';

import '../domain/notification_action.dart';
import '../domain/notification_target.dart';

/// The payload of a notification: the ids of what it opens, never its content (#39). A message's notification opens
/// its Conversazione, `[account, conversation]` (with a Codice di accesso, `[account, conversation, null, message]`,
/// #466: its button acts on that message); an Account's group summary `[account]` (#210); a failed send its
/// message, `{"sent": account, "message": id, "conversation": id}` (#422; `{"sent": account}` before).
String encodePayload(NotificationTarget target, {String? messageId}) => jsonEncode(switch (target) {
  ConversationTarget(:final conversation) => [
    conversation.accountId,
    conversation.conversationId,
    if (messageId != null) ...[null, messageId],
  ],
  AccountTarget(:final accountId) => [accountId],
  SentTarget(:final accountId, :final messageId, :final conversationId) => {
    'sent': accountId,
    'message': ?messageId,
    'conversation': ?conversationId,
  },
});

/// What [payload] opens; null for anything [encodePayload] did not write.
NotificationTarget? decodePayload(String? payload) => switch (_decode(payload)) {
  [final String accountId, final String conversationId] ||
  [
    final String accountId,
    final String conversationId,
    null,
    String(),
  ] => ConversationTarget((accountId: accountId, conversationId: conversationId)),
  [final String accountId] => AccountTarget(accountId),
  {'sent': final String accountId} && final Map<String, Object?> sent => SentTarget(
    accountId,
    messageId: _string(sent['message']),
    conversationId: _string(sent['conversation']),
  ),
  _ => null,
};

/// The Azione of the button [actionId] (its [NotificationAction] name) of the notification of [payload]; null for a
/// tap on the notification itself, an unknown button, or one not on a Conversazione.
/// Also a [payload] of [encodeAction], whatever [actionId] says.
NotificationActionTap? decodeAction(String? payload, String? actionId) => switch (_decode(payload)) {
  [final String accountId, final String conversationId] => _tap(accountId, conversationId, actionId),
  [final String accountId, final String conversationId, null, final String messageId] => _tap(
    accountId,
    conversationId,
    actionId,
    messageId,
  ),
  [final String accountId, final String conversationId, final String name] => _tap(accountId, conversationId, name),
  [final String accountId, final String conversationId, final String name, final String messageId] => _tap(
    accountId,
    conversationId,
    name,
    messageId,
  ),
  _ => null,
};

NotificationActionTap? _tap(String accountId, String conversationId, String? name, [String? messageId]) =>
    switch (_action(name)) {
      final action? => NotificationActionTap(
        conversation: (accountId: accountId, conversationId: conversationId),
        action: action,
        messageId: messageId,
      ),
      null => null,
    };

/// A button that carries what it does, where the OS hands back one string for it (Windows' arguments):
/// `[account, conversation, action]`, and the message when the Azione is on it alone.
String encodeAction(NotificationActionTap tap) =>
    jsonEncode([tap.conversation.accountId, tap.conversation.conversationId, tap.action.name, ?tap.messageId]);

String? _string(Object? value) => value is String ? value : null;

NotificationAction? _action(String? name) => NotificationAction.values.asNameMap()[name];

Object? _decode(String? payload) {
  if (payload == null) return null;
  try {
    return jsonDecode(payload);
  } on FormatException catch (_) {
    return null;
  }
}

/// The notification id of the message [messageId] (#238), the same in every run (`Object.hash` is seeded per process):
/// a later sync, or another isolate, finds it to take it away. Never its Account's [groupId].
int notificationId(String accountId, String messageId) {
  final id = _fnv('$accountId\u0000$messageId');
  return id == groupId(accountId) ? id ^ 1 : id;
}

/// The id of the group summary «N nuovi messaggi» of [accountId] (Android), the same as before #238: an update
/// replaces the group notification of an earlier version.
int groupId(String accountId) => _fnv('group\u0000$accountId');

/// 32-bit FNV-1a, kept to a positive 31-bit int.
int _fnv(String s) {
  var hash = 0x811c9dc5;
  for (final unit in s.codeUnits) {
    hash = ((hash ^ unit) * 0x01000193) & 0xffffffff;
  }
  return hash & 0x7fffffff;
}
