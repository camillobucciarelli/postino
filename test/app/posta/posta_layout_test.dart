// The Posta layout (the twin of posta_layout.dart for the mutation test) reads its URI: /posta is the list alone, a
// child route opens its Conversazione beside it. Where the focus, Indietro, Invia and a refused send go from there.
import 'dart:async';

import 'package:flutter/foundation.dart';
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:postino/app/posta/posta_routes.dart' show openConversation;
import 'package:postino/core/domain/result.dart';
import 'package:postino/design_system/design_system.dart';
import 'package:postino/features/posta/presentation/conversation_view.dart';
import 'package:postino/i18n/strings.g.dart';
import 'package:postino/main.dart';
import 'package:routefly/routefly.dart';

import '../../support/fake_mail_provider.dart';
import '../../support/harness.dart';
import '../../support/open_draft.dart';
import '../../support/system_back.dart';

late Harness h;

/// The Provider of a1.
late FakeMailProvider gmail;

/// Starts on the Posta unificata, 1600 px wide: a1 with «Cena» (t, with a file) and «Altro» (o), b1 with «Di b».
Future<void> _start(WidgetTester tester) async {
  tester.view
    ..physicalSize = const Size(1600, 900)
    ..devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  h = await Harness.create();
  gmail = await h.addAccount('a1');
  gmail
    ..deliver(msg('m1', conversationId: 't', subject: 'Cena', date: DateTime.utc(2026, 10, 2), isRead: true))
    ..deliver(msg('o1', conversationId: 'o', subject: 'Altro', date: DateTime.utc(2026, 10), isRead: true))
    ..attach('m1', 'Contratto.pdf', [1, 2, 3]);
  (await h.addAccount('b1')).deliver(msg('b1', conversationId: 'b', subject: 'Di b', isRead: true));
  LocaleSettings.setLocaleSync(AppLocale.it);
  await tester.pumpWidget(TranslationProvider(child: const PostinoApp()));
  // Routefly keeps the last navigation in statics.
  unawaited(Routefly.navigate(routePaths.posta.path));
  await tester.pumpAndSettle();
}

/// Frames plus the event queue; bounded pumps, never pumpAndSettle: the Snackbar ticks while shown.
Future<void> _settle(WidgetTester tester) async {
  for (var i = 0; i < 8; i++) {
    await tester.pump(const Duration(milliseconds: 100));
    await tester.runAsync(pumpEventQueue);
  }
}

Future<void> _tap(WidgetTester tester, Finder f) async {
  await tester.tap(f);
  await _settle(tester);
}

Finder _row(String account, String id) => find.byKey(ValueKey('row-$account-$id'));
Finder get _composer => find.byType(PostinoComposerLayout);

Finder _field(String label) => find.descendant(
  of: find.byWidgetPredicate((w) => w is PostinoComposerField && w.label == label),
  matching: find.byType(TextField),
);

List<String> get _path => Routefly.currentUri.pathSegments;

T? _around<T extends Widget>() => FocusManager.instance.primaryFocus?.context?.findAncestorWidgetOfExactType<T>();

/// Opens «Cena» and writes its Inoltra, ready for Invia.
Future<void> _forward(WidgetTester tester) async {
  await _tap(tester, _row('a1', 'm1'));
  await _tap(tester, find.byKey(const ValueKey('forward')));
  await tester.enterText(_field('A'), 'ada@example.com');
  await _settle(tester);
}

/// flutter_quill reads the platform once: macOS, as the app in QA. A composer left open is closed: its Bozza is
/// flushed before the tree and the database go.
void _on(TargetPlatform platform, String name, Future<void> Function(WidgetTester) body) =>
    testWidgets(name, (tester) async {
      debugDefaultTargetPlatformOverride = platform;
      try {
        await body(tester);
        if (_composer.evaluate().isNotEmpty) {
          await tester.sendKeyEvent(LogicalKeyboardKey.escape);
          await _settle(tester);
        }
      } finally {
        debugDefaultTargetPlatformOverride = null;
      }
    });

void main() {
  testWidgets('/posta shows the list alone; opening a row opens its Conversazione beside it', (tester) async {
    await _start(tester);
    expect(find.byType(ConversationView), findsNothing);

    await tester.tap(_row('a1', 'm1'));
    await tester.pumpAndSettle();
    expect(find.byType(ConversationView), findsOneWidget);
    expect(_row('a1', 'm1'), findsOneWidget, reason: 'the list stays beside it');
    expect(_row('b1', 'b1'), findsOneWidget, reason: 'the one it was opened from, not the inbox of its Account');
    expect(_around<PostinoMessageTile>()?.subject, 'Cena', reason: 'the focus stays on the row');
  });

  testWidgets('Indietro from the inbox of an Account goes to the Posta unificata; from there it leaves the app', (
    tester,
  ) async {
    final system = SystemBack.install(tester);
    await _start(tester);
    expect(system.frameworkHandlesBack, isFalse);
    unawaited(Routefly.navigate(routePaths.posta.$accountId.path.changes({'accountId': 'a1'})));
    await tester.pumpAndSettle();
    expect(_row('b1', 'b1'), findsNothing);

    await system.press(tester);
    expect(_path, ['posta']);
    expect(_row('b1', 'b1'), findsOneWidget);
    expect(system.exits, 0);
    await system.press(tester);
    expect(system.exits, 1);
  });

  // The Bozza in the panel on desktop (#425), in the route elsewhere: the rest is the same.
  for (final platform in [TargetPlatform.macOS, TargetPlatform.android, TargetPlatform.iOS]) {
    final inPanel = platform == TargetPlatform.macOS;
    void openDraft() => inPanel ? openInPanel() : expect(_path[2], 'bozza');

    group('Invia on ${platform.name}', () {
      _on(platform, 'goes back to the Conversazione it answers, which takes the focus', (tester) async {
        await _start(tester);
        await _forward(tester);
        openDraft();
        await _tap(tester, find.byTooltip('Invia'));
        expect(_path, ['posta', 'a1', 'conversazione', 't']);
        expect(_composer, findsNothing);
        expect(_around<ConversationView>()?.conversationId, 't');
        expect(find.text("In attesa d'invio"), findsOneWidget);
      });

      _on(platform, 'still preparing when another Conversazione is opened: that one stays open', (tester) async {
        await _start(tester);
        await _forward(tester);
        gmail.holdAttachment = Completer<void>();
        await _tap(tester, find.byTooltip('Invia'));
        openConversation('a1', 'o');
        await _settle(tester);
        gmail.holdAttachment!.complete();
        await _settle(tester);
        expect(find.text("In attesa d'invio"), findsOneWidget);
        expect(_path, ['posta', 'a1', 'conversazione', 'o']);
      });

      _on(platform, 'still preparing when another Bozza is opened: that one stays open', (tester) async {
        await _start(tester);
        await _forward(tester);
        gmail.holdAttachment = Completer<void>();
        await _tap(tester, find.byTooltip('Invia'));
        await _tap(tester, _row('a1', 'o1'));
        await _tap(tester, find.byKey(const ValueKey('reply')));
        openDraft();
        final other = _path;
        final draft = inPanel ? openInPanel() : null;
        if (inPanel) expect(draft!.from, 'o');
        gmail.holdAttachment!.complete();
        await _settle(tester);
        expect(find.text("In attesa d'invio"), findsOneWidget);
        expect(_path, other);
        if (inPanel) expect(openInPanel(), same(draft));
        expect(_composer, findsOneWidget);
      });

      _on(platform, 'refused for good: a Snackbar says so, and Riprova reopens the Bozza', (tester) async {
        await _start(tester);
        gmail.sendFailure = const RejectedFailure('no');
        await _forward(tester);
        await _tap(tester, find.byTooltip('Invia'));
        h.clock.advance(PostinoMotion.undoWindow);
        await _settle(tester);
        await tester.pump(PostinoMotion.undoWindow);
        await _settle(tester);
        expect(find.text('Invio non riuscito'), findsOneWidget);
        await _tap(tester, find.widgetWithText(PostinoButton, 'Riprova'));
        openDraft();
        expect(_composer, findsOneWidget);
      });
    });
  }
}
