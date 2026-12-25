// The buttons of a notification on Windows, Linux and the Apple platforms (#211).
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:postino/core/data/notification_buttons.dart';
import 'package:postino/core/data/notification_payload.dart';
import 'package:postino/core/domain/notification_action.dart';

const _t = (accountId: 'a1', conversationId: 't-a');
String _label(NotificationAction a) => 'label-${a.name}';

void main() {
  test('Windows: each button hands back its Azione on the Conversazione', () {
    final buttons = windowsButtons(_t, const [NotificationAction.archive, NotificationAction.delete], _label);

    expect([for (final b in buttons) b.content], ['label-archive', 'label-delete']);
    expect(
      [for (final b in buttons) decodeAction(b.arguments, b.arguments)],
      [
        const NotificationActionTap(conversation: _t, action: NotificationAction.archive),
        const NotificationActionTap(conversation: _t, action: NotificationAction.delete),
      ],
    );
  });

  test('Linux: the key of a button is its Azione', () {
    final buttons = linuxButtons(const [NotificationAction.star], _label);
    expect([for (final b in buttons) (b.key, b.label)], [('star', 'label-star')]);
  });

  test('Apple: one category per choice with buttons; Elimina destructive, Elimina and Archivia after unlocking', () {
    final categories = {for (final c in darwinCategories(_label, copyInForeground: true)) c.identifier: c};

    // 5 with one button, 20 with two different ones, 6 that start with «Copia codice» (#466).
    expect(categories, hasLength(31));
    final defaults = categories[darwinCategoryOf(buttonsOf(notificationActionsDefault))]!;
    expect(
      [for (final a in defaults.actions) (a.identifier, a.title)],
      [('archive', 'label-archive'), ('markRead', 'label-markRead')],
    );
    Set<DarwinNotificationActionOption> options(NotificationAction a) =>
        categories[darwinCategoryOf([a])]!.actions.single.options;
    expect(options(NotificationAction.delete), {
      DarwinNotificationActionOption.destructive,
      DarwinNotificationActionOption.authenticationRequired,
    });
    expect(options(NotificationAction.archive), {DarwinNotificationActionOption.authenticationRequired});
    expect(options(NotificationAction.star), isEmpty);
    expect(options(NotificationAction.markRead), isEmpty);
  });

  group('Copia codice (#466)', () {
    test('Windows: its button carries the message, the others do not', () {
      final buttons = windowsButtons(
        _t,
        const [NotificationAction.copyCode, NotificationAction.archive],
        _label,
        messageId: 'm1',
      );
      expect(
        [for (final b in buttons) decodeAction(b.arguments, b.arguments)],
        [
          const NotificationActionTap(conversation: _t, action: NotificationAction.copyCode, messageId: 'm1'),
          const NotificationActionTap(conversation: _t, action: NotificationAction.archive),
        ],
      );
    });

    test('Apple: first, alone or before any Azione; on iOS it opens Postino, on macOS it does not', () {
      Set<DarwinNotificationActionOption> options({required bool ios}) {
        final categories = {for (final c in darwinCategories(_label, copyInForeground: ios)) c.identifier: c};
        for (final other in [null, ...NotificationAction.choices]) {
          final actions = [NotificationAction.copyCode, ?other];
          expect(
            [for (final a in categories[darwinCategoryOf(actions)]!.actions) a.identifier],
            [for (final a in actions) a.name],
          );
        }
        return categories[darwinCategoryOf(const [NotificationAction.copyCode])]!.actions.single.options;
      }

      expect(options(ios: true), {
        DarwinNotificationActionOption.authenticationRequired,
        DarwinNotificationActionOption.foreground,
      });
      expect(options(ios: false), {DarwinNotificationActionOption.authenticationRequired});
    });
  });
}
