// `c` and `p` outside the Posta layout (#492, ADR 0014): the Ricerca, a Sezione, the Conversazione opened on its own and
// the Sessione di smistamento, where `c` does nothing. The composer opens over the page, which is still there after it.
import 'dart:async';

// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get_it/get_it.dart';
import 'package:postino/core/data/postino_database.dart';
import 'package:postino/design_system/design_system.dart';
import 'package:postino/features/composizione/presentation/composer_view.dart';
import 'package:postino/features/posta/presentation/conversation_view.dart';
import 'package:postino/features/posta/presentation/inbox_section_screen.dart';
import 'package:postino/features/posta/presentation/search_screen.dart';
import 'package:postino/features/posta/presentation/triage_screen.dart';
import 'package:postino/features/segnalazione/domain/problem_report_config.dart';
import 'package:postino/i18n/strings.g.dart';
import 'package:postino/main.dart';
import 'package:routefly/routefly.dart';

import '../../support/fake_mail_provider.dart';
import '../../support/harness.dart';

/// Two Accounts, each with four Conversazioni da leggere, in turn from the oldest, a1's; the Posta unificata, or the inbox of [accountId].
/// Gives their Providers.
Future<List<FakeMailProvider>> _start(WidgetTester tester, {String? accountId}) async {
  tester.view
    ..physicalSize = const Size(1600, 900)
    ..devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final h = await Harness.create();
  final providers = <FakeMailProvider>[];
  for (final id in ['a1', 'a2']) {
    final p = await h.addAccount(id);
    providers.add(p);
    for (var i = 1; i <= 4; i++) {
      p.deliver(msg('$id-$i', subject: 'Fattura $i', date: DateTime.utc(2026, 10, i, id == 'a1' ? 9 : 10)));
    }
  }
  LocaleSettings.setLocaleSync(AppLocale.it);
  await tester.pumpWidget(TranslationProvider(child: const PostinoApp()));
  // Routefly keeps the last navigation in statics.
  unawaited(
    Routefly.navigate(
      accountId == null ? routePaths.posta.path : routePaths.posta.$accountId.path.changes({'accountId': accountId}),
    ),
  );
  await _settle(tester);
  return providers;
}

/// The database and the log answer outside the fake time of the test.
Future<void> _settle(WidgetTester tester) async {
  for (var i = 0; i < 6; i++) {
    await tester.pump(const Duration(milliseconds: 100));
    await tester.runAsync(pumpEventQueue);
  }
  await tester.pump();
}

Future<void> _key(WidgetTester tester, LogicalKeyboardKey key, {String? character}) async {
  await tester.sendKeyEvent(key, character: character);
  await _settle(tester);
}

/// The Ricerca with results, the focus on the first.
Future<void> _search(WidgetTester tester) async {
  await tester.tap(find.byTooltip('Cerca'));
  await _settle(tester);
  await tester.enterText(find.byType(TextField), 'fattura');
  await _settle(tester);
  await _key(tester, LogicalKeyboardKey.arrowDown);
}

/// «Mostra tutti» of Da leggere.
Future<void> _section(WidgetTester tester) async {
  await tester.tap(find.widgetWithText(PostinoButton, 'Mostra tutti'));
  await _settle(tester);
}

Future<void> _triage(WidgetTester tester) async {
  await tester.tap(find.widgetWithText(PostinoButton, 'Smista'));
  await _settle(tester);
}

/// The Conversazione of the first card (the oldest: a1's), opened on its own over the Sessione.
Future<void> _conversation(WidgetTester tester) async {
  await _triage(tester);
  await _key(tester, LogicalKeyboardKey.enter);
}

Future<void> _close(WidgetTester tester) async {
  await tester.tap(find.byTooltip('Chiudi'));
  await _settle(tester);
}

/// The app gone, with Routefly (whose stack is in statics) back on the Posta alone for the next test.
Future<void> _end(WidgetTester tester) async {
  unawaited(Routefly.navigate(routePaths.posta.path));
  await _settle(tester);
  await tester.pumpWidget(const SizedBox.shrink());
  await tester.runAsync(pumpEventQueue);
}

ComposerView _composer(WidgetTester tester) => tester.widget(find.byType(ComposerView));

Finder get _toField => find.descendant(
  of: find.byWidgetPredicate((w) => w is PostinoComposerField && w.label == 'A'),
  matching: find.byType(TextField),
);

String _to(WidgetTester tester) => tester.widget<TextField>(_toField).controller!.text;

void main() {
  group('c writes a new message', () {
    for (final (name, open, page) in [
      ('the Ricerca', _search, SearchScreen),
      ('a Sezione', _section, InboxSectionScreen),
    ]) {
      for (final (from, account) in [('a2', 'a2'), (null, 'a1')]) {
        testWidgets('from $name of ${from ?? 'the Posta unificata'}, as $account', (tester) async {
          await _start(tester, accountId: from);
          await open(tester);
          expect(find.byType(page), findsOneWidget);
          await _key(tester, LogicalKeyboardKey.keyC, character: 'c');
          expect(_composer(tester).accountId, account);
          expect(_to(tester), isEmpty);
          await _close(tester);
          expect(find.byType(ComposerView), findsNothing);
          expect(find.byType(page), findsOneWidget);
          await _end(tester);
        });
      }
    }

    testWidgets('from the Conversazione opened on its own, as its Account', (tester) async {
      // The second card, of a2: a1 is the first by position.
      await _start(tester);
      await _triage(tester);
      await _key(tester, LogicalKeyboardKey.keyJ);
      await _key(tester, LogicalKeyboardKey.enter);
      expect(tester.widget<ConversationView>(find.byType(ConversationView)).accountId, 'a2');
      await _key(tester, LogicalKeyboardKey.keyC, character: 'c');
      expect(_composer(tester).accountId, 'a2');
      expect(_to(tester), isEmpty);
      await _close(tester);
      expect(find.byType(ConversationView), findsOneWidget);
      await _end(tester);
    });
  });

  testWidgets('after Invia of a new message the focus is back on the row it was on', (tester) async {
    await _start(tester);
    await _search(tester);
    await _key(tester, LogicalKeyboardKey.keyJ);
    String? row() => primaryFocus?.context?.findAncestorWidgetOfExactType<PostinoMessageTile>()?.subject;
    final before = row();
    expect(before, isNotNull);
    // Beside the list: it must not take the focus.
    expect(find.byType(ConversationView), findsOneWidget);
    await _key(tester, LogicalKeyboardKey.keyC, character: 'c');
    await tester.enterText(_toField, 'ada@example.com');
    await _settle(tester);
    await tester.tap(find.byTooltip('Invia'));
    await _settle(tester);
    await _settle(tester);
    expect(find.byType(ComposerView), findsNothing);
    expect(row(), before);
    await _end(tester);
  });

  testWidgets('c does nothing in the Sessione di smistamento', (tester) async {
    await _start(tester);
    await _triage(tester);
    await _key(tester, LogicalKeyboardKey.keyC, character: 'c');
    expect(find.byType(ComposerView), findsNothing);
    expect(find.text('1 di 8'), findsOneWidget);
    await _end(tester);
  });

  testWidgets('in the field of the Ricerca c and p are letters', (tester) async {
    await _start(tester);
    await tester.tap(find.byTooltip('Cerca'));
    await _settle(tester);
    await _key(tester, LogicalKeyboardKey.keyC, character: 'c');
    await _key(tester, LogicalKeyboardKey.keyP, character: 'p');
    expect(find.byType(ComposerView), findsNothing);
    await _end(tester);
  });

  group('p opens «Segnala un problema» over', () {
    for (final (name, open, page) in [
      ('the Ricerca', _search, SearchScreen),
      ('a Sezione', _section, InboxSectionScreen),
      ('the Conversazione opened on its own', _conversation, ConversationView),
      ('the Sessione di smistamento', _triage, TriageScreen),
    ]) {
      testWidgets('$name, which is still there once closed', (tester) async {
        await _start(tester);
        await open(tester);
        expect(find.byType(page), findsOneWidget);
        await _key(tester, LogicalKeyboardKey.keyP, character: 'p');
        expect(_to(tester), problemReportAddress);
        await _close(tester);
        expect(find.byType(ComposerView), findsNothing);
        expect(find.byType(page), findsOneWidget);
        await _end(tester);
      });
    }
  });

  testWidgets('p waits for the reply being prepared in the Sessione: one composer', (tester) async {
    final providers = await _start(tester);
    final db = GetIt.I<PostinoDatabase>();
    await tester.runAsync(() => db.delete(db.bodies).go());
    final gate = Completer<void>();
    for (final p in providers) {
      p.holdBody = gate;
    }
    await _triage(tester);
    await _key(tester, LogicalKeyboardKey.keyR, character: 'r');
    await _key(tester, LogicalKeyboardKey.keyP, character: 'p');
    expect(find.byType(ComposerView, skipOffstage: false), findsNothing);
    gate.complete();
    await _settle(tester);
    await _settle(tester);
    expect(find.byType(ComposerView, skipOffstage: false), findsOneWidget);
    expect(_to(tester), isNot(problemReportAddress));
    await _end(tester);
  });

  testWidgets('r and Invio wait for the report being prepared in the Sessione: one composer, then the card', (
    tester,
  ) async {
    await _start(tester);
    await _triage(tester);
    final card = primaryFocus;
    // The log answers only in _settle: the other keys come first.
    await tester.sendKeyEvent(LogicalKeyboardKey.keyP, character: 'p');
    await tester.sendKeyEvent(LogicalKeyboardKey.keyR, character: 'r');
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await _settle(tester);
    expect(find.byType(ConversationView, skipOffstage: false), findsNothing);
    expect(find.byType(ComposerView, skipOffstage: false), findsOneWidget);
    expect(_to(tester), problemReportAddress);
    await _close(tester);
    expect(primaryFocus, card);
    // The Sessione answers again.
    await _key(tester, LogicalKeyboardKey.enter);
    expect(find.byType(ConversationView), findsOneWidget);
    await _end(tester);
  });

  testWidgets('a page left while the report is prepared: it opens in the Posta', (tester) async {
    await _start(tester);
    await _search(tester);
    await tester.sendKeyEvent(LogicalKeyboardKey.keyP, character: 'p');
    // The log answers only in _settle: the page goes first.
    unawaited(Routefly.navigate(routePaths.posta.path));
    for (var i = 0; i < 10; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    expect(find.byType(SearchScreen, skipOffstage: false), findsNothing);
    expect(find.byType(ComposerView), findsNothing);
    await _settle(tester);
    expect(_to(tester), problemReportAddress);
    await _end(tester);
  });
}
