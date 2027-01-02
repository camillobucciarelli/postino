// The menu of «Da» in the app: on iOS and Android it leaves the focus, and the keyboard, where they were; on desktop
// it takes the focus, so the arrows and Esc are its own and not the panel's (#425).
import 'package:flutter/gestures.dart' show PointerDeviceKind;
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:postino/design_system/design_system.dart';

import '../../support/open_draft.dart';
import '../../support/panel_steps.dart';

Finder get _other => find.widgetWithText(MenuItemButton, 'b1@example.com');
Finder get _from => find.byType(PostinoSenderPicker);

void main() {
  for (final platform in [TargetPlatform.android, TargetPlatform.iOS]) {
    onPlatform(platform, 'on ${platform.name} the field keeps the focus and the keyboard, open and after the choice', (
      tester,
    ) async {
      await start(tester, size: const Size(390, 844));
      await tapOn(tester, find.text('Scrivi'));
      await tapOn(tester, field('A'));
      final node = FocusManager.instance.primaryFocus;
      void writing(String when) {
        expect(FocusManager.instance.primaryFocus, same(node), reason: when);
        expect(focusIn<PostinoComposerField>()?.label, 'A', reason: when);
        expect(tester.testTextInput.isVisible, isTrue, reason: when);
      }

      writing('before');
      await tapOn(tester, _from);
      expect(_other.hitTestable(), findsOneWidget);
      writing('open');
      await tapOn(tester, _other);
      expect(tester.widget<PostinoSenderPicker>(_from).selectedId, 'b1');
      writing('chosen');
    });
  }

  for (final platform in [TargetPlatform.macOS, TargetPlatform.windows, TargetPlatform.linux]) {
    for (final (how, open) in <(String, Future<void> Function(WidgetTester))>[
      (
        'a click',
        (t) async {
          await t.tap(_from, kind: PointerDeviceKind.mouse);
          await settle(t);
        },
      ),
      (
        'a click from a field',
        (t) async {
          await t.tap(field('Oggetto'), kind: PointerDeviceKind.mouse);
          await settle(t);
          await t.tap(_from, kind: PointerDeviceKind.mouse);
          await settle(t);
        },
      ),
      (
        'the keyboard',
        (t) async {
          Focus.of(t.element(find.descendant(of: _from, matching: find.byType(PostinoAccountMark)))).requestFocus();
          await t.pump();
          await press(t, LogicalKeyboardKey.enter);
        },
      ),
    ]) {
      onPlatform(platform, 'on ${platform.name}, opened with $how, Esc closes it and then the panel', (tester) async {
        await start(tester);
        await tapOn(tester, find.text('Scrivi'));
        await open(tester);
        expect(_other.hitTestable(), findsOneWidget);
        await press(tester, LogicalKeyboardKey.escape);
        expect(_other.hitTestable(), findsNothing);
        openInPanel();
        expect(focusInPanel, isTrue);
        await press(tester, LogicalKeyboardKey.escape);
        expect(panel.draft, isNull);
      });
    }
  }
}
