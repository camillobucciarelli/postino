// A send the Provider refuses for good after the Annulla invio window (#422): with the app in front a Snackbar
// «Invio non riuscito» with Riprova (it reopens the Bozza); with the app in the background a local notification,
// whose tap reopens the Bozza too (the Inviati, when the message is no longer there).
import 'dart:async';

import 'package:flutter/foundation.dart';
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get_it/get_it.dart';
import 'package:postino/core/data/send_failure_relay.dart';
import 'package:postino/core/domain/notification_target.dart';
import 'package:postino/core/domain/result.dart';
import 'package:postino/core/domain/send_failures.dart';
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

Finder _field(String label) => find.descendant(
  of: find.byWidgetPredicate((w) => w is PostinoComposerField && w.label == label),
  matching: find.byType(TextField),
);

/// The app on the Posta unificata, with one Conversazione; the Provider refuses every send unless [refused] is false.
Future<void> _start(WidgetTester tester, {bool refused = true}) async {
  tester.view
    ..physicalSize = const Size(1600, 900)
    ..devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  h = await Harness.create();
  gmail = await h.addAccount('a1');
  gmail.deliver(
    msg('m1', conversationId: 't', from: 'bruno@example.com', subject: 'Cena', date: DateTime.utc(2026, 10, 1, 9)),
  );
  if (refused) gmail.sendFailure = const RejectedFailure('no');
  LocaleSettings.setLocaleSync(AppLocale.it);
  await tester.pumpWidget(TranslationProvider(child: const PostinoApp()));
  unawaited(Routefly.navigate(routePaths.posta.path));
  await tester.pumpAndSettle();
}

/// A new message sent from the app, whose send the Provider will refuse.
Future<void> _sendRefused(WidgetTester tester, {bool refused = true}) async {
  await _start(tester, refused: refused);
  await tester.tap(find.text('Scrivi'));
  await tester.pumpAndSettle();
  await tester.enterText(_field('A'), 'ada@example.com');
  await tester.enterText(_field('Oggetto'), 'Saluti');
  await tester.tap(find.byTooltip('Invia'));
  await _settle(tester);
}

/// The Annulla window ends: the message is sent, and its Snackbar goes (a failure waits for it).
Future<void> _windowEnds(WidgetTester tester) async {
  h.clock.advance(PostinoMotion.undoWindow);
  await _settle(tester);
  await tester.pump(PostinoMotion.undoWindow);
  await _settle(tester);
  await _settle(tester);
}

void _onMac(String name, Future<void> Function(WidgetTester) body) => testWidgets(name, (tester) async {
  debugDefaultTargetPlatformOverride = TargetPlatform.macOS;
  try {
    await body(tester);
  } finally {
    debugDefaultTargetPlatformOverride = null;
  }
});

void main() {
  _onMac('with the app in front the refusal shows «Invio non riuscito» with Riprova, which reopens the Bozza', (
    tester,
  ) async {
    await _sendRefused(tester);
    await _windowEnds(tester);

    expect(find.text('Invio non riuscito'), findsOneWidget);
    expect(h.notifications.sendFailures, isEmpty);
    await tester.tap(find.widgetWithText(PostinoButton, 'Riprova'));
    await _settle(tester);
    expect(Routefly.currentUri.pathSegments[2], 'bozza');
  });

  for (final action in ['reply', 'forward']) {
    _onMac('Riprova on a refused $action reopens its Bozza, whose Invia goes back to the Conversazione', (
      tester,
    ) async {
      await _start(tester);
      await tester.tap(find.byKey(const ValueKey('row-a1-m1')));
      await _settle(tester);
      await tester.tap(find.byKey(ValueKey(action)));
      await _settle(tester);
      // A forward has no recipient yet, nor a Conversazione to thread in: it goes back to the one it came from.
      if (action == 'forward') await tester.enterText(_field('A'), 'ada@example.com');
      await tester.tap(find.byTooltip('Invia'));
      await _settle(tester);
      await _windowEnds(tester);

      await tester.tap(find.widgetWithText(PostinoButton, 'Riprova'));
      await _settle(tester);
      expect(Routefly.currentUri.pathSegments[2], 'bozza');
      expect(Routefly.currentUri.queryParameters['from'], 't');
    });
  }

  _onMac('a refusal while the Impostazioni are open over the Posta is still seen', (tester) async {
    await _sendRefused(tester);
    unawaited(Routefly.push<void>(routePaths.impostazioni.path));
    await _settle(tester);
    await _windowEnds(tester);

    expect(find.text('Invio non riuscito'), findsOneWidget);
  });

  _onMac('a refusal during the Annulla of another send waits for its window, then shows', (tester) async {
    await _sendRefused(tester, refused: false);
    expect(find.text("In attesa d'invio"), findsOneWidget);
    unawaited(
      GetIt.I<SendFailures>().report((accountId: 'a1', messageId: '<old@x>', conversationId: null), subject: 'Vecchio'),
    );
    await _settle(tester);

    expect(find.widgetWithText(PostinoButton, 'Annulla'), findsOneWidget, reason: 'the failure does not take it away');
    expect(find.text('Invio non riuscito'), findsNothing);
    await tester.pump(PostinoMotion.undoWindow);
    await _settle(tester);
    await tester.pump(const Duration(seconds: 1));
    await _settle(tester);
    expect(find.text("In attesa d'invio"), findsNothing);
    expect(find.text('Invio non riuscito'), findsOneWidget);
  });

  _onMac('with the app in the background the refusal is a notification, and no Snackbar', (tester) async {
    await _sendRefused(tester);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
    await _windowEnds(tester);

    final (failure, subject) = h.notifications.sendFailures.single;
    expect((failure.accountId, failure.conversationId, subject), ('a1', null, 'Saluti'));
    expect(find.text('Invio non riuscito'), findsNothing, reason: 'no Snackbar for nobody looking');
  });

  _onMac("a refusal in a background task (Android's WorkManager) is a Snackbar while the app is in front", (
    tester,
  ) async {
    await _start(tester);
    const failure = (accountId: 'a1', messageId: '<m9@x>', conversationId: null);

    expect(await tester.runAsync(() => relayFailureToApp(failure, 'Saluti')), isTrue);
    await _settle(tester);
    expect(find.text('Invio non riuscito'), findsOneWidget);

    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
    const wait = Duration(milliseconds: 50);
    expect(await tester.runAsync(() => relayFailureToApp(failure, 'Saluti', wait: wait)), isFalse);
  });

  // Not on macOS: a tap there shows the desktop window first.
  testWidgets('a tap on the notification reopens the Bozza of the failed message', (tester) async {
    await _sendRefused(tester);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
    await _windowEnds(tester);
    // The tap brings the app back in front.
    for (final state in [AppLifecycleState.hidden, AppLifecycleState.inactive, AppLifecycleState.resumed]) {
      tester.binding.handleAppLifecycleStateChanged(state);
    }

    final (failure, _) = h.notifications.sendFailures.single;
    h.notifications.tap(SentTarget('a1', messageId: failure.messageId));
    await _settle(tester);
    expect(Routefly.currentUri.pathSegments[2], 'bozza');
    expect(find.byType(PostinoComposerLayout), findsOneWidget);
  });

  // A tap is an Intent any app can send on Android: it never takes back a send that did not fail.
  testWidgets('a tap naming a message still queued leaves it queued and opens the Inviati', (tester) async {
    await _start(tester, refused: false);
    await tester.tap(find.text('Scrivi'));
    await tester.pumpAndSettle();
    final id = Routefly.currentUri.pathSegments[3];
    await tester.enterText(_field('A'), 'ada@example.com');
    await tester.tap(find.byTooltip('Invia'));
    await _settle(tester);

    h.notifications.tap(SentTarget('a1', messageId: id));
    await _settle(tester);
    expect(Routefly.currentUri.pathSegments, ['posta', 'a1', 'etichetta', 'SENT']);
    await _windowEnds(tester);
    expect(gmail.sent.map((s) => s.$1), [id]);
  });

  for (final (name, target) in [
    ('a message no longer there', const SentTarget('a1', messageId: '<gone@x>')),
    ('an older notification, without its message', const SentTarget('a1')),
  ]) {
    testWidgets('a tap on the notification of $name opens the Inviati of the Account', (tester) async {
      await _start(tester);

      h.notifications.tap(target);
      await _settle(tester);
      expect(Routefly.currentUri.pathSegments, ['posta', 'a1', 'etichetta', 'SENT']);
    });
  }
}
