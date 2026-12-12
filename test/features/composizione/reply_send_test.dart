// Invia on a Rispondi, Rispondi a tutti or Inoltra (#422): back to the Conversazione it started from, wherever it
// was open (the list's, the search's, a Sezione's), with the Snackbar of Annulla invio still there; Nuovo messaggio
// goes back to the list.
import 'dart:async';

import 'package:flutter/foundation.dart';
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:postino/app/posta/posta_routes.dart' show openSection;
import 'package:postino/design_system/design_system.dart';
import 'package:postino/features/posta/domain/inbox_sections.dart';
import 'package:postino/features/posta/presentation/conversation_view.dart';
import 'package:postino/features/posta/presentation/inbox_section_screen.dart';
import 'package:postino/features/posta/presentation/search_screen.dart';
import 'package:postino/i18n/strings.g.dart';
import 'package:postino/main.dart';
import 'package:routefly/routefly.dart';

import '../../support/fake_mail_provider.dart';
import '../../support/harness.dart';

const _desktop = Size(1600, 900);
const _phone = Size(390, 844);

late Harness h;
late FakeMailProvider gmail;

Future<void> _start(WidgetTester tester, {Size size = _desktop}) async {
  tester.view
    ..physicalSize = size
    ..devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  h = await Harness.create();
  gmail = await h.addAccount('a1');
  gmail.deliver(
    msg(
      'm1',
      conversationId: 't',
      from: 'bruno@example.com',
      to: ['a1@example.com', 'carla@example.com'],
      subject: 'Cena',
      date: DateTime.utc(2026, 10, 1, 9),
      isRead: true,
      isStarred: true,
    ),
  );
  LocaleSettings.setLocaleSync(AppLocale.it);
  await tester.pumpWidget(TranslationProvider(child: const PostinoApp()));
  unawaited(Routefly.navigate(routePaths.posta.path));
  await tester.pumpAndSettle();
}

/// flutter_quill reads the platform once: macOS, as the app in QA; semantics on, for the labels.
void _onMac(String name, Future<void> Function(WidgetTester) body) => testWidgets(name, (tester) async {
  debugDefaultTargetPlatformOverride = TargetPlatform.macOS;
  final semantics = tester.ensureSemantics();
  try {
    await body(tester);
  } finally {
    semantics.dispose();
    debugDefaultTargetPlatformOverride = null;
  }
});

/// Frames plus the event queue; bounded pumps, never pumpAndSettle: the Snackbar ticks while shown.
Future<void> _settle(WidgetTester tester) async {
  for (var i = 0; i < 4; i++) {
    await tester.pump(const Duration(milliseconds: 100));
    await tester.runAsync(pumpEventQueue);
  }
}

Future<void> _tap(WidgetTester tester, Finder f) async {
  await tester.tap(f);
  await _settle(tester);
}

Finder _field(String label) => find.descendant(
  of: find.byWidgetPredicate((w) => w is PostinoComposerField && w.label == label),
  matching: find.byType(TextField),
);

/// Opens the Conversazione of the list, takes [action] (the key of its button) and sends.
Future<void> _replyAndSend(WidgetTester tester, String action, {bool section = false}) async {
  // A Sezione lists the row under the one it opens too.
  final row = find.byKey(const ValueKey('row-a1-m1'));
  await _tap(tester, section ? row.last : row);
  await _tap(tester, find.byKey(ValueKey(action)));
  if (action == 'forward') await tester.enterText(_field('A'), 'ada@example.com');
  await _tap(tester, find.byTooltip('Invia'));
}

void main() {
  for (final action in ['reply', 'reply-all', 'forward']) {
    for (final size in [_desktop, _phone]) {
      _onMac('$action then Invia goes back to the Conversazione, with Annulla invio, at ${size.width.toInt()} px', (
        tester,
      ) async {
        await _start(tester, size: size);
        await _replyAndSend(tester, action);

        expect(Routefly.currentUri.pathSegments, ['posta', 'a1', 'conversazione', 't']);
        expect(find.byType(ConversationView), findsOneWidget);
        expect(find.byType(PostinoComposerLayout), findsNothing);
        expect(find.text("In attesa d'invio"), findsOneWidget);
      });
    }
  }

  _onMac('«Annulla» after the return reopens the Bozza, and Invia goes back to the Conversazione again', (
    tester,
  ) async {
    await _start(tester);
    await _replyAndSend(tester, 'reply');
    await _tap(tester, find.widgetWithText(PostinoButton, 'Annulla'));

    expect(Routefly.currentUri.pathSegments[2], 'bozza');
    expect(find.byType(PostinoComposerLayout), findsOneWidget);
    await _tap(tester, find.byTooltip('Invia'));
    expect(Routefly.currentUri.pathSegments, ['posta', 'a1', 'conversazione', 't']);
  });

  _onMac('Nuovo messaggio goes back to the list', (tester) async {
    await _start(tester);
    await _tap(tester, find.text('Scrivi'));
    await tester.enterText(_field('A'), 'ada@example.com');
    await tester.enterText(_field('Oggetto'), 'Saluti');
    await _tap(tester, find.byTooltip('Invia'));

    expect(Routefly.currentUri.pathSegments, ['posta']);
    expect(find.byType(ConversationView), findsNothing);
    expect(find.text("In attesa d'invio"), findsOneWidget);
  });

  for (final size in [_desktop, _phone]) {
    _onMac('from the search, Invia goes back to the search with the Conversazione open, at ${size.width.toInt()} px', (
      tester,
    ) async {
      await _start(tester, size: size);
      await _tap(tester, find.byTooltip('Cerca'));
      await tester.enterText(find.byType(TextField), 'cena');
      await tester.pump(const Duration(milliseconds: 200));
      await _settle(tester);
      await _replyAndSend(tester, 'reply');
      await _settle(tester); // the page's pop transition

      expect(find.byType(SearchScreen), findsOneWidget);
      expect(find.byType(ConversationView), findsOneWidget);
      expect(find.byType(PostinoComposerLayout), findsNothing);
      expect(find.text("In attesa d'invio"), findsOneWidget);
    });
  }

  _onMac('from a Sezione, Invia goes back to the Sezione with the Conversazione open', (tester) async {
    await _start(tester);
    openSection(InboxSection.starred);
    await _settle(tester);
    await _replyAndSend(tester, 'reply', section: true);
    await _settle(tester); // the page's pop transition

    expect(find.byType(InboxSectionScreen), findsOneWidget);
    expect(find.byType(ConversationView), findsOneWidget);
    expect(find.byType(PostinoComposerLayout), findsNothing);
    expect(find.text("In attesa d'invio"), findsOneWidget);
  });

  _onMac('from the search, «Annulla» reopens the Bozza over the search, and Invia goes back to it again', (
    tester,
  ) async {
    await _start(tester);
    await _tap(tester, find.byTooltip('Cerca'));
    await tester.enterText(find.byType(TextField), 'cena');
    await tester.pump(const Duration(milliseconds: 200));
    await _settle(tester);
    await _replyAndSend(tester, 'reply');
    await _settle(tester);
    await _tap(tester, find.widgetWithText(PostinoButton, 'Annulla'));
    expect(find.byType(PostinoComposerLayout), findsOneWidget);

    await _tap(tester, find.byTooltip('Invia'));
    await _settle(tester);
    expect(find.byType(SearchScreen), findsOneWidget);
    expect(find.byType(PostinoComposerLayout), findsNothing);
  });
}
