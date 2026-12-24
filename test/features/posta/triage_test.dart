// The Sessione di smistamento (#442) in the app: from «Smista» to the summary, with the swipes, the keyboard, Annulla
// within and after its window, the Conversazione and the answer opened over it.
import 'dart:async';

// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart' show CustomSemanticsAction;
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:postino/core/domain/mail_action.dart';
import 'package:postino/core/domain/mail_sync.dart';
import 'package:postino/core/domain/swipe_actions.dart';
import 'package:postino/core/domain/swipe_actions_repository.dart';
import 'package:postino/design_system/design_system.dart';
import 'package:postino/features/composizione/presentation/composer_view.dart';
import 'package:postino/features/posta/presentation/conversation_view.dart';
import 'package:postino/features/posta/presentation/triage_screen.dart';
import 'package:postino/i18n/strings.g.dart';
import 'package:postino/main.dart';
import 'package:routefly/routefly.dart';

import '../../support/fake_mail_provider.dart';
import '../../support/harness.dart';
import '../../support/system_back.dart';

late Harness _h;
late SystemBack _system;

/// Da leggere `1..3` (1 the oldest) and a read one in the Account `a1`, one da leggere (the oldest of all) in `a2`.
Future<FakeMailProvider> _start(WidgetTester tester, {Size size = const Size(420, 900), String? accountId}) async {
  _system = SystemBack.install(tester);
  tester.view
    ..physicalSize = size
    ..devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  _h = await Harness.create();
  final p = await _h.addAccount('a1');
  for (var i = 1; i <= 3; i++) {
    p.deliver(msg('$i', subject: 'Oggetto $i', fromName: 'Ada $i', date: DateTime.utc(2026, 10, 1, 9, i)));
  }
  p.deliver(msg('letto', subject: 'Letto', date: DateTime.utc(2026, 10), isRead: true));
  final other = await _h.addAccount('a2');
  other.deliver(msg('altro', subject: 'Altro account', date: DateTime.utc(2026, 9)));
  LocaleSettings.setLocaleSync(AppLocale.it);
  await tester.pumpWidget(TranslationProvider(child: const PostinoApp()));
  unawaited(
    Routefly.navigate(
      accountId == null ? routePaths.posta.path : routePaths.posta.$accountId.path.changes({'accountId': accountId}),
    ),
  );
  await _settle(tester);
  await _smista(tester);
  return p;
}

/// The database and the queue answer outside the fake time of the test.
Future<void> _settle(WidgetTester tester) async {
  for (var i = 0; i < 6; i++) {
    await tester.pump(const Duration(milliseconds: 100));
    await tester.runAsync(pumpEventQueue);
  }
  await tester.pump();
}

Future<void> _smista(WidgetTester tester) async {
  await tester.tap(find.widgetWithText(PostinoButton, 'Smista'));
  await _settle(tester);
  expect(find.byType(TriageScreen), findsOneWidget);
}

String? get _subject => switch (find.byType(PostinoTriageCard).evaluate()) {
  final cards when cards.isEmpty => null,
  final cards => (cards.last.widget as PostinoTriageCard).subject,
};

Finder _command(String name) => find.byKey(ValueKey('triage-$name'));

Future<void> _tap(WidgetTester tester, String name) async {
  await tester.tap(_command(name));
  await _settle(tester);
}

Future<void> _key(WidgetTester tester, LogicalKeyboardKey key, {String? character}) async {
  await tester.sendKeyEvent(key, character: character);
  await _settle(tester);
}

Future<void> _drag(WidgetTester tester, Offset by) async {
  await tester.timedDragFrom(tester.getCenter(find.byType(PostinoTriageCard)), by, const Duration(milliseconds: 200));
  await _settle(tester);
}

Future<void> _windowOver(WidgetTester tester) async {
  _h.clock.advance(PostinoMotion.undoWindow);
  await tester.pump(PostinoMotion.undoWindow + const Duration(seconds: 1));
  await _settle(tester);
}

void main() {
  testWidgets('«Smista» is on Da leggere only, and opens what is da leggere of the view, the oldest first', (
    tester,
  ) async {
    await _start(tester);
    expect(find.text('1 di 4'), findsOneWidget);
    expect(_subject, 'Altro account');
    await _system.press(tester);
    expect(find.byType(TriageScreen), findsNothing);
    expect(find.widgetWithText(PostinoButton, 'Smista'), findsOneWidget);
  });

  testWidgets('from the inbox of an Account only its own', (tester) async {
    await _start(tester, accountId: 'a1');
    expect(find.text('1 di 3'), findsOneWidget);
    expect(_subject, 'Oggetto 1');
  });

  testWidgets('a swipe each way runs the default Azione, and the summary counts them', (tester) async {
    final p = await _start(tester);
    await _tap(tester, 'skip');
    await _drag(tester, const Offset(-250, 0));
    await _drag(tester, const Offset(250, 0));
    await _drag(tester, const Offset(0, -300));
    await _windowOver(tester);
    expect(
      {for (final c in p.actionCalls) c.$1: c.$2},
      {'1': const Archive(), '2': const MarkRead(), '3': const Star()},
    );
    expect(find.text('Fatto per oggi'), findsOneWidget);
    expect(find.text('3 conversazioni smistate.'), findsOneWidget);
    for (final label in ['Archiviate', 'Segnate come lette', 'Con Stella', 'Saltate']) {
      expect(find.text(label), findsOneWidget, reason: label);
    }
    await _tap(tester, 'done');
    expect(find.byType(TriageScreen), findsNothing);
  });

  testWidgets('the directions are those of the Impostazioni', (tester) async {
    final p = await _start(tester, accountId: 'a1');
    unawaited(getIt<SwipeActionsRepository>().set(SwipeDirection.down, SwipeAction.star));
    await _settle(tester);
    await _tap(tester, 'down');
    await _windowOver(tester);
    expect(p.actionCalls.map((c) => (c.$1, c.$2)), [('1', const Star())]);
  });

  testWidgets('keyboard: the arrows and the letters act, j skips, z goes back, Esc leaves', (tester) async {
    final p = await _start(tester, accountId: 'a1');
    await _key(tester, LogicalKeyboardKey.arrowLeft);
    expect(_subject, 'Oggetto 2');
    await _key(tester, LogicalKeyboardKey.keyJ, character: 'j');
    expect(_subject, 'Oggetto 3');
    await _key(tester, LogicalKeyboardKey.digit3, character: '#');
    expect(find.text('Fatto per oggi'), findsOneWidget);
    await _key(tester, LogicalKeyboardKey.keyZ, character: 'z');
    expect(_subject, 'Oggetto 3');
    await _key(tester, LogicalKeyboardKey.keyE, character: 'e');
    await _windowOver(tester);
    expect({for (final c in p.actionCalls) c.$1: c.$2}, {'1': const Archive(), '3': const Archive()});
    await _key(tester, LogicalKeyboardKey.escape);
    expect(find.byType(TriageScreen), findsNothing);
  });

  testWidgets('showing a card does not mark it read; mail that arrives is not added', (tester) async {
    final p = await _start(tester, accountId: 'a1');
    p.deliver(msg('nuova', subject: 'Nuova', date: DateTime.utc(2026, 10, 2)));
    unawaited(getIt<MailSync>().syncAll());
    await _settle(tester);
    expect(find.text('1 di 3'), findsOneWidget);
    expect(p.actionCalls, isEmpty);
  });

  testWidgets('Annulla within the window: the Provider never hears of it', (tester) async {
    final p = await _start(tester, accountId: 'a1');
    await _tap(tester, 'left');
    await _tap(tester, 'undo');
    expect(_subject, 'Oggetto 1');
    await _windowOver(tester);
    expect(p.actionCalls, isEmpty);
    expect(tester.widget<PostinoIconButton>(_command('undo')).onPressed, isNull);
  });

  testWidgets('Annulla after the window, back to the first card: each Conversazione is as it was', (tester) async {
    final p = await _start(tester, accountId: 'a1');
    await _tap(tester, 'left');
    await _tap(tester, 'down');
    await _tap(tester, 'right');
    await _windowOver(tester);
    expect(p.actionCalls, hasLength(3));
    for (final _ in [1, 2, 3]) {
      await _tap(tester, 'undo');
    }
    expect(_subject, 'Oggetto 1');
    final after = {for (final c in p.actionCalls.skip(3)) c.$1: c.$2.wanted};
    expect(after, {'1': Placement.inbox, '2': Placement.inbox, '3': false});
    await _key(tester, LogicalKeyboardKey.escape);
    await _smista(tester);
    expect(find.text('1 di 3'), findsOneWidget);
  });

  testWidgets('left halfway, it starts again after what it went past', (tester) async {
    await _start(tester, accountId: 'a1');
    await _tap(tester, 'skip');
    await _tap(tester, 'up');
    await _tap(tester, 'exit');
    await _smista(tester);
    expect(find.text('1 di 1'), findsOneWidget);
    expect(_subject, 'Oggetto 3');
    await _tap(tester, 'skip');
    await _tap(tester, 'done');
    await _smista(tester);
    expect(find.text('1 di 3'), findsOneWidget, reason: 'to the end: the next one has them all');
  });

  for (final width in [420.0, 1200.0]) {
    testWidgets('$width: «leggi tutto» opens the Conversazione, Esc comes back to the same card', (tester) async {
      await _start(tester, size: Size(width, 900), accountId: 'a1');
      await tester.tap(find.byType(PostinoTriageCard));
      await _settle(tester);
      expect(find.byType(ConversationView), findsOneWidget);
      expect(tester.widget<PostinoAppBar>(find.byType(PostinoAppBar).last).onBack, isNotNull);
      await _key(tester, LogicalKeyboardKey.escape);
      expect(find.byType(ConversationView), findsNothing);
      expect(_subject, 'Oggetto 1');
      await _key(tester, LogicalKeyboardKey.arrowRight);
      expect(_subject, 'Oggetto 2', reason: 'the card has the focus back');
    });
  }

  testWidgets('archived from the Conversazione, the next card is in front', (tester) async {
    await _start(tester, accountId: 'a1');
    await _key(tester, LogicalKeyboardKey.enter);
    await _key(tester, LogicalKeyboardKey.keyE, character: 'e');
    expect(find.byType(ConversationView), findsNothing);
    expect(_subject, 'Oggetto 2');
  });

  testWidgets('Rispondi ora: closed without sending the card stays', (tester) async {
    await _start(tester, accountId: 'a1');
    await _tap(tester, 'reply');
    expect(find.byType(ComposerView), findsOneWidget);
    await _key(tester, LogicalKeyboardKey.escape);
    expect(find.byType(ComposerView), findsNothing);
    expect(_subject, 'Oggetto 1');
  });

  testWidgets('Rispondi ora: after Invia the Conversazione is read and the next card comes', (tester) async {
    final p = await _start(tester, accountId: 'a1');
    await _tap(tester, 'reply');
    tester.widget<ComposerView>(find.byType(ComposerView)).onQueued('a1', '<x>', _h.clock.now());
    await _settle(tester);
    expect(_subject, 'Oggetto 2');
    await _windowOver(tester);
    expect(p.actionCalls.map((c) => (c.$1, c.$2)), contains(('1', const MarkRead())));
  });

  testWidgets('Etichette: closed with no change the card stays', (tester) async {
    await _start(tester, accountId: 'a1');
    await _key(tester, LogicalKeyboardKey.keyL, character: 'l');
    expect(find.byType(PostinoLabelPicker), findsOneWidget);
    await _key(tester, LogicalKeyboardKey.escape);
    expect(_subject, 'Oggetto 1');
  });

  testWidgets('Etichette: a change goes on, and Annulla takes the Etichetta off again', (tester) async {
    final p = await _start(tester, accountId: 'a1');
    Set<String> changed() => {for (final c in p.actionCalls) '${c.$1} ${c.$2}'};
    await _key(tester, LogicalKeyboardKey.keyL, character: 'l');
    await tester.tap(find.descendant(of: find.byType(PostinoLabelPicker), matching: find.text('Viaggi')));
    await _settle(tester);
    await _key(tester, LogicalKeyboardKey.escape);
    expect(_subject, 'Oggetto 2');
    await _windowOver(tester);
    expect(changed(), {'1 ${const ApplyLabel('Label_12')}'});
    await _tap(tester, 'undo');
    expect(_subject, 'Oggetto 1');
    await _windowOver(tester);
    expect(changed(), {'1 ${const ApplyLabel('Label_12')}', '1 ${const RemoveLabel('Label_12')}'});
  });

  testWidgets('the screen reader has the Azioni on the card, by name', (tester) async {
    final semantics = tester.ensureSemantics();
    await _start(tester, accountId: 'a1');
    final node = tester.getSemantics(find.byType(PostinoTriageDeck));
    expect(node.label, startsWith('1 di 3: Ada 1, Oggetto 1'));
    tester.semantics.customAction(
      find.semantics.byLabel(RegExp('^1 di 3: Ada 1')),
      const CustomSemanticsAction(label: 'Archivia'),
    );
    await _settle(tester);
    expect(_subject, 'Oggetto 2');
    semantics.dispose();
  });

  for (final (size, scale) in const [(Size(360, 640), 2.0), (Size(740, 360), 1.0), (Size(320, 568), 1.0)]) {
    testWidgets('fits $size with text at $scale', (tester) async {
      tester.platformDispatcher.textScaleFactorTestValue = scale;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      await _start(tester, size: size, accountId: 'a1');
      expect(tester.takeException(), isNull);
      expect(tester.getSize(find.byType(PostinoTriageCard)).height, greaterThan(150));
    });
  }
}
