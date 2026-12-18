// Invia on a Rispondi, Rispondi a tutti or Inoltra (#422): back to the Conversazione it started from, wherever it
// was open (the list's, the search's, a Sezione's), with the Snackbar of Annulla invio still there; Nuovo messaggio
// goes back to the list.
import 'dart:async';

import 'package:flutter/foundation.dart';
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get_it/get_it.dart';
import 'package:postino/app/posta/posta_routes.dart' show openSection;
import 'package:postino/core/domain/mail_sync.dart';
import 'package:postino/core/domain/message.dart';
import 'package:postino/core/domain/result.dart';
import 'package:postino/core/domain/sync_status.dart';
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

/// The search, with the Conversazione of the list among its results.
Future<void> _search(WidgetTester tester) async {
  await _tap(tester, find.byTooltip('Cerca'));
  await tester.enterText(find.byType(TextField), 'cena');
  await tester.pump(const Duration(milliseconds: 200));
  await _settle(tester);
}

/// Whether the keyboard focus is in the open Conversazione (ADR 0014).
bool _focusInConversation() =>
    FocusManager.instance.primaryFocus?.context?.findAncestorWidgetOfExactType<ConversationView>() != null;

Finder _field(String label) => find.descendant(
  of: find.byWidgetPredicate((w) => w is PostinoComposerField && w.label == label),
  matching: find.byType(TextField),
);

/// Opens the Conversazione of the list, takes [action] (the key of its button), writes and sends: the focus is in the
/// composer, as after typing.
Future<void> _replyAndSend(WidgetTester tester, String action, {bool section = false}) async {
  // A Sezione lists the row under the one it opens too.
  final row = find.byKey(const ValueKey('row-a1-m1'));
  await _tap(tester, section ? row.last : row);
  await _tap(tester, find.byKey(ValueKey(action)));
  if (action == 'forward') await tester.enterText(_field('A'), 'ada@example.com');
  await tester.enterText(_field('Oggetto'), 'Re: Cena!');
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

  for (final size in [_desktop, _phone]) {
    _onMac('from a Sezione, Invia goes back to the Sezione with the Conversazione open, at ${size.width.toInt()} px', (
      tester,
    ) async {
      await _start(tester, size: size);
      openSection(InboxSection.starred);
      await _settle(tester);
      await _replyAndSend(tester, 'reply', section: true);
      await _settle(tester); // the page's pop transition

      expect(find.byType(InboxSectionScreen), findsOneWidget);
      expect(find.byType(ConversationView), findsOneWidget);
      expect(find.byType(PostinoComposerLayout), findsNothing);
      expect(find.text("In attesa d'invio"), findsOneWidget);
      expect(_focusInConversation(), isTrue);
    });

    _onMac('after Invia the focus is in the Conversazione, at ${size.width.toInt()} px', (tester) async {
      await _start(tester, size: size);
      await _replyAndSend(tester, 'reply');
      await _settle(tester);

      expect(_focusInConversation(), isTrue);
    });

    _onMac('from the search, after Invia the focus is in its Conversazione, at ${size.width.toInt()} px', (
      tester,
    ) async {
      await _start(tester, size: size);
      await _search(tester);
      await _replyAndSend(tester, 'reply');
      await _settle(tester);

      expect(_focusInConversation(), isTrue);
    });
  }

  _onMac('Esc closes the composer opened over the search (ADR 0014)', (tester) async {
    await _start(tester);
    await _search(tester);
    await _tap(tester, find.byKey(const ValueKey('row-a1-m1')));
    await _tap(tester, find.byKey(const ValueKey('reply')));
    expect(find.byType(PostinoComposerLayout), findsOneWidget);

    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await _settle(tester);
    await _settle(tester); // the page's pop transition
    expect(find.byType(PostinoComposerLayout), findsNothing);
    expect(find.byType(SearchScreen), findsOneWidget);
  });

  _onMac('Chiudi while the reply from the search is prepared: the search stays, with Annulla invio', (tester) async {
    await _start(tester);
    final held = _Held(GetIt.I<MailSync>());
    await GetIt.I.unregister<MailSync>();
    GetIt.I.registerSingleton<MailSync>(held);
    await _search(tester);
    await _tap(tester, find.byKey(const ValueKey('row-a1-m1')));
    await _tap(tester, find.byKey(const ValueKey('reply')));
    await _tap(tester, find.byTooltip('Invia'));
    // The composer's, on top of the search's.
    await _tap(tester, find.byTooltip('Chiudi').last);
    await _settle(tester); // the page's pop transition
    held.hold.complete();
    await _settle(tester);
    await _settle(tester);

    expect(find.byType(SearchScreen), findsOneWidget);
    expect(find.byType(PostinoComposerLayout), findsNothing);
    expect(find.text("In attesa d'invio"), findsOneWidget);
  });

  _onMac('«Annulla» after leaving the search reopens the Bozza in the Posta, back to the Conversazione', (
    tester,
  ) async {
    await _start(tester);
    await _search(tester);
    await _replyAndSend(tester, 'reply');
    await _settle(tester);
    Navigator.of(tester.element(find.byType(SearchScreen))).pop();
    await _settle(tester);
    await _settle(tester); // the page's pop transition
    expect(find.byType(SearchScreen), findsNothing);

    await _tap(tester, find.widgetWithText(PostinoButton, 'Annulla'));
    expect(Routefly.currentUri.pathSegments[2], 'bozza');
    expect(Routefly.currentUri.queryParameters['from'], 't');
    expect(find.byType(PostinoComposerLayout), findsOneWidget);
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

/// The real engine, whose [send] waits for [hold]: the engine preparing the message.
class _Held(final MailSync real) extends Fake implements MailSync {
  final hold = Completer<void>();

  @override
  Future<Result<DateTime>> send(String a, OutgoingMessage m) async {
    await hold.future;
    return real.send(a, m);
  }

  @override
  Future<void> syncAll() => real.syncAll();
  @override
  Future<bool> refresh() => real.refresh();
  @override
  Stream<Map<String, SyncStatus>> watchSyncStatus() => real.watchSyncStatus();
  @override
  Future<Result<void>> openConversation(String a, String c, {String? view}) => real.openConversation(a, c, view: view);
  @override
  Future<Result<void>> fetchBody(String a, String m) => real.fetchBody(a, m);
  @override
  Future<bool> saveDraft(String a, OutgoingMessage d) => real.saveDraft(a, d);
  @override
  Future<void> flushDrafts(String a) => real.flushDrafts(a);
  @override
  Future<String?> cancelSend(String a, String m, {bool onlyFailed = false}) =>
      real.cancelSend(a, m, onlyFailed: onlyFailed);
  @override
  Future<void> flushOutbox(String a) => real.flushOutbox(a);
  @override
  Future<Result<OutgoingMessage>> openDraft(String a, String m) => real.openDraft(a, m);
}
