import 'package:flutter_local_notifications/flutter_local_notifications.dart';

import '../domain/mail_notification.dart';
import '../domain/notification_action.dart';
import 'notification_payload.dart';

/// The buttons of a notification on each OS (#211), titled by their label. None opens the app (iOS and Android run
/// them in a background isolate) but «Copia codice» on iOS; the OS dismisses the notification on a tap.
typedef ActionLabel = String Function(NotificationAction action);

/// Android: the button's id is the Azione's name.
List<AndroidNotificationAction> androidButtons(List<NotificationAction> actions, ActionLabel label) => [
  for (final a in actions)
    AndroidNotificationAction(
      a.name,
      label(a),
      semanticAction: switch (a) {
        NotificationAction.archive => SemanticAction.archive,
        NotificationAction.markRead => SemanticAction.markAsRead,
        NotificationAction.delete => SemanticAction.delete,
        NotificationAction.star || NotificationAction.snooze || NotificationAction.copyCode => SemanticAction.none,
      },
    ),
];

/// Linux: the action's key is the Azione's name.
List<LinuxNotificationAction> linuxButtons(List<NotificationAction> actions, ActionLabel label) => [
  for (final a in actions) LinuxNotificationAction(key: a.name, label: label(a)),
];

/// Windows hands back only the button's arguments: they carry the Conversazione too ([encodeAction]), and for a
/// Codice di accesso the message [messageId].
List<WindowsAction> windowsButtons(
  ConversationKey conversation,
  List<NotificationAction> actions,
  ActionLabel label, {
  String? messageId,
}) => [
  for (final a in actions)
    WindowsAction(
      content: label(a),
      arguments: encodeAction(
        NotificationActionTap(
          conversation: conversation,
          action: a,
          messageId: a == NotificationAction.copyCode ? messageId : null,
        ),
      ),
    ),
];

/// iOS and macOS: the category of a notification with [actions]; null without buttons.
String? darwinCategoryOf(List<NotificationAction> actions) =>
    actions.isEmpty ? null : 'postino:${actions.map((a) => a.name).join(',')}';

/// iOS and macOS register their categories once, at start: every choice of the Impostazione has its own, so a change
/// holds from the next notification, without a restart. So the title of «Copia codice» (#466) cannot name the code.
/// [copyInForeground]: iOS refuses the clipboard to an app in the background, so there the button opens Postino.
List<DarwinNotificationCategory> darwinCategories(ActionLabel label, {required bool copyInForeground}) {
  const choices = <NotificationAction?>[null, ...NotificationAction.choices];
  final byId = <String, List<NotificationAction>>{
    for (final first in choices)
      for (final second in choices)
        if (buttonsOf((first: first, second: second)) case final buttons when buttons.isNotEmpty)
          darwinCategoryOf(buttons)!: buttons,
    for (final other in choices)
      if (buttonsOf((first: NotificationAction.copyCode, second: other)) case final buttons)
        darwinCategoryOf(buttons)!: buttons,
  };
  return [
    for (final MapEntry(key: id, value: buttons) in byId.entries)
      DarwinNotificationCategory(
        id,
        actions: [
          for (final a in buttons)
            DarwinNotificationAction.plain(
              a.name,
              label(a),
              options: {
                if (a == NotificationAction.delete) DarwinNotificationActionOption.destructive,
                // What takes mail out of the inbox asks to unlock first: not from a locked phone's screen.
                if (a != NotificationAction.star && a != NotificationAction.markRead)
                  DarwinNotificationActionOption.authenticationRequired,
                if (a == NotificationAction.copyCode && copyInForeground) DarwinNotificationActionOption.foreground,
              },
            ),
        ],
      ),
  ];
}
