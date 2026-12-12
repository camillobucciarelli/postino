// A send the Provider refuses for good after the Annulla invio window (#422): with the app in front a Snackbar
// «Invio non riuscito» with Riprova (it reopens the Bozza); with the app in the background a local notification,
// whose tap opens the Inviati of the Account.
import 'dart:async';

import 'package:flutter/foundation.dart';
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:postino/core/domain/notification_target.dart';
import 'package:postino/core/domain/result.dart';
import 'package:postino/design_system/design_system.dart';
import 'package:postino/i18n/strings.g.dart';
import 'package:postino/main.dart';
import 'package:routefly/routefly.dart';

import '../../support/fake_mail_provider.dart';
import '../../support/harness.dart';

late Harness h;
late FakeMailProvider gmail;

/// Frames plus the event queue; bounded pumps, never pumpAndSettle: the Snackbar ticks while shown.
Future<void> _settle(WidgetTester tester) async {
  for (var i = 0; i < 4; i++) {
    await tester.pump(const Duration(milliseconds: 100));
    await tester.runAsync(pumpEventQueue);
  }
}

/// A new message sent from the app, whose send the Provider will refuse.
Future<void> _sendRefused(WidgetTester tester) async {
  tester.view
    ..physicalSize = const Size(1600, 900)
    ..devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  h = await Harness.create();
  gmail = await h.addAccount('a1');
  gmail.sendFailure = const RejectedFailure('no');
  LocaleSettings.setLocaleSync(AppLocale.it);
  await tester.pumpWidget(TranslationProvider(child: const PostinoApp()));
  unawaited(Routefly.navigate(routePaths.posta.path));
  await tester.pumpAndSettle();
  await tester.tap(find.text('Scrivi'));
  await tester.pumpAndSettle();
  for (final label in ['A', 'Oggetto']) {
    final field = find.descendant(
      of: find.byWidgetPredicate((w) => w is PostinoComposerField && w.label == label),
      matching: find.byType(TextField),
    );
    await tester.enterText(field, label == 'A' ? 'ada@example.com' : 'Saluti');
  }
  await tester.tap(find.byTooltip('Invia'));
  await _settle(tester);
}

Future<void> _windowEnds(WidgetTester tester) async {
  h.clock.advance(PostinoMotion.undoWindow);
  await _settle(tester);
}

void main() {
  testWidgets('with the app in front the refusal shows «Invio non riuscito» with Riprova, which reopens the Bozza', (
    tester,
  ) async {
    debugDefaultTargetPlatformOverride = TargetPlatform.macOS;
    addTearDown(() => debugDefaultTargetPlatformOverride = null);
    await _sendRefused(tester);
    await _windowEnds(tester);

    expect(find.text('Invio non riuscito'), findsOneWidget);
    expect(h.notifications.sendFailures, isEmpty);
    await tester.tap(find.widgetWithText(PostinoButton, 'Riprova'));
    await _settle(tester);
    expect(Routefly.currentUri.pathSegments[2], 'bozza');
  });

  testWidgets('with the app in the background the refusal is a notification, and no Snackbar', (tester) async {
    debugDefaultTargetPlatformOverride = TargetPlatform.macOS;
    addTearDown(() => debugDefaultTargetPlatformOverride = null);
    await _sendRefused(tester);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
    await _windowEnds(tester);

    final (account, _, title, body) = h.notifications.sendFailures.single;
    expect((account, title, body), ('a1', 'Invio non riuscito', 'Saluti'));
    expect(find.text('Invio non riuscito'), findsNothing, reason: 'no Snackbar for nobody looking');
  });

  testWidgets('a tap on the notification opens the Inviati of the Account', (tester) async {
    await _sendRefused(tester);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
    await _windowEnds(tester);

    h.notifications.tap(const SentTarget('a1'));
    await _settle(tester);
    expect(Routefly.currentUri.pathSegments, ['posta', 'a1', 'etichetta', 'SENT']);
  });
}
