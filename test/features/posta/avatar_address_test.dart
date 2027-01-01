// The Avatar takes its tint from the sender's address (ADR 0009, #492): the list, the open Conversazione and the card of
// the Sessione di smistamento all give it the same one.
import 'dart:async';

// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:postino/design_system/design_system.dart';
import 'package:postino/i18n/strings.g.dart';
import 'package:postino/main.dart';
import 'package:routefly/routefly.dart';

import '../../support/fake_mail_provider.dart';
import '../../support/harness.dart';

Future<void> _settle(WidgetTester tester) async {
  for (var i = 0; i < 6; i++) {
    await tester.pump(const Duration(milliseconds: 100));
    await tester.runAsync(pumpEventQueue);
  }
}

List<String> _addresses(WidgetTester tester, Type within) => [
  for (final a in tester.widgetList<PostinoAvatar>(
    find.descendant(of: find.byType(within), matching: find.byType(PostinoAvatar)),
  ))
    a.address,
];

void main() {
  for (final name in ['Ada Neri', null]) {
    testWidgets('a sender ${name ?? 'without a name'}: one address in the list, the Conversazione and the card', (
      tester,
    ) async {
      tester.view
        ..physicalSize = const Size(1600, 900)
        ..devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final h = await Harness.create();
      (await h.addAccount('a1')).deliver(msg('m1', from: 'ada@example.test', fromName: name));
      LocaleSettings.setLocaleSync(AppLocale.it);
      await tester.pumpWidget(TranslationProvider(child: const PostinoApp()));
      unawaited(Routefly.navigate(routePaths.posta.path));
      await _settle(tester);
      expect(_addresses(tester, PostinoMessageTile), ['ada@example.test']);

      await tester.tap(find.widgetWithText(PostinoButton, 'Smista'));
      await _settle(tester);
      expect(_addresses(tester, PostinoTriageCard), ['ada@example.test']);

      // The card opens the whole Conversazione.
      await tester.tap(find.byType(PostinoTriageCard));
      await _settle(tester);
      expect(_addresses(tester, PostinoThreadMessage), ['ada@example.test']);
      unawaited(Routefly.navigate(routePaths.posta.path));
      await _settle(tester);
    });
  }
}
