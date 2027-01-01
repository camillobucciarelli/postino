// The open Conversazione (the twin of conversation_view.dart for the mutation test): what reads it, which messages show
// expanded, when a body is downloaded, the replies it starts and its bars by width. The rest is in conversation_test.dart.
import 'dart:async';

import 'package:flutter/foundation.dart';
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:postino/app/posta/posta_routes.dart' show openSection;
import 'package:postino/core/data/outbox_store.dart';
import 'package:postino/core/data/postino_database.dart';
import 'package:postino/core/domain/account.dart';
import 'package:postino/core/domain/accounts_repository.dart';
import 'package:postino/core/domain/conflict.dart';
import 'package:postino/core/domain/draft_conflict.dart';
import 'package:postino/core/domain/inbox_repository.dart';
import 'package:postino/core/domain/message.dart';
import 'package:postino/design_system/design_system.dart';
import 'package:postino/features/posta/domain/inbox_sections.dart';
import 'package:postino/features/posta/presentation/conversation_view.dart';
import 'package:postino/i18n/strings.g.dart';
import 'package:postino/main.dart';
import 'package:routefly/routefly.dart';

import '../../../support/fake_mail_provider.dart';
import '../../../support/harness.dart';
import '../../../support/ui.dart';

const _desktop = Size(1600, 900);
const _phone = Size(390, 844);

late Harness h;
late FakeMailProvider gmail;

DateTime _day(int d) => DateTime.utc(2026, 10, d, 9);

Finder _message(String id) => find.byKey(ValueKey('message-$id'));

bool _expanded(WidgetTester tester, String id) => tester.widget<PostinoThreadMessage>(_message(id)).expanded;

/// Starts the app at [size] with Account a1 and what [mailbox] delivers to its Provider.
Future<void> _start(WidgetTester tester, Size size, void Function(FakeMailProvider p) mailbox) async {
  tester.view
    ..physicalSize = size
    ..devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  h = await Harness.create();
  gmail = await h.addAccount('a1');
  mailbox(gmail);
  LocaleSettings.setLocaleSync(AppLocale.it);
  await tester.pumpWidget(TranslationProvider(child: const PostinoApp()));
  // Routefly keeps the last navigation in statics.
  unawaited(Routefly.navigate(routePaths.posta.path));
  await tester.pumpAndSettle();
}

/// Conversazione t (m1, m2, m3 the latest) and o (o1), all read.
void _two(FakeMailProvider p) => p
  ..deliver(msg('m1', conversationId: 't', snippet: 'Venerdì?', date: _day(1), isRead: true))
  ..deliver(msg('m2', conversationId: 't', snippet: 'Sì!', date: _day(2), isRead: true))
  ..deliver(msg('m3', conversationId: 't', subject: 'Cena', date: _day(3), isRead: true))
  ..deliver(msg('o1', conversationId: 'o', subject: 'Altro', date: _day(4), isRead: true));

/// Conversazione t: m1 (read) in the inbox, its body synced; e2, the latest, only in an Etichetta: no body yet.
void _noBody(FakeMailProvider p) => p
  ..deliver(msg('m1', conversationId: 't', snippet: 'Venerdì?', date: _day(1), isRead: true))
  ..deliver(msg('e2', conversationId: 't', date: _day(2), isRead: true, labelIds: const ['Label_12']));

/// Frames plus the event queue: the database answers between frames.
Future<void> _settle(WidgetTester tester) async {
  await tester.pumpAndSettle();
  await tester.runAsync(pumpEventQueue);
  await tester.pumpAndSettle();
}

Future<void> _tap(WidgetTester tester, Finder f) async {
  await tester.tap(f);
  await _settle(tester);
}

Future<void> _key(WidgetTester tester, LogicalKeyboardKey key) async {
  await tester.sendKeyEvent(key);
  await _settle(tester);
}

Finder _row(String latest) => find.byKey(ValueKey('row-a1-$latest'));
Finder _avatar(String id) => find.descendant(of: _message(id), matching: find.byType(PostinoAvatar));

/// The ids of the messages set read on the Provider.
Set<String> get _readIds => {
  for (final (ids, read) in gmail.readCalls)
    if (read) ...ids,
};

/// The Bozze kept here.
Future<List<OutgoingMessage>> _drafts() async => [
  for (final d in await getIt<OutboxStore>().pendingDrafts('a1')) d.draft,
];

/// flutter_quill reads the platform once: macOS, as the app in QA. A composer left open is closed: its Bozza is
/// flushed before the tree and the database go.
void _onMac(String name, Future<void> Function(WidgetTester) body) => testWidgets(name, (tester) async {
  debugDefaultTargetPlatformOverride = TargetPlatform.macOS;
  try {
    await body(tester);
    if (find.byType(PostinoComposerLayout).evaluate().isNotEmpty) await _key(tester, LogicalKeyboardKey.escape);
  } finally {
    debugDefaultTargetPlatformOverride = null;
  }
});

void main() {
  group('expanded and read', () {
    testWidgets('the unread ones and the latest show expanded, the other read ones not', (tester) async {
      await _start(tester, _phone, (p) {
        p
          ..deliver(msg('m1', conversationId: 't', date: _day(1)))
          ..deliver(msg('m2', conversationId: 't', date: _day(2), isRead: true))
          ..deliver(msg('m3', conversationId: 't', date: _day(3), isRead: true));
      });
      await _tap(tester, _row('m3'));
      expect(
        [
          for (final id in ['m1', 'm2', 'm3']) _expanded(tester, id),
        ],
        [true, false, true],
      );
    });

    testWidgets('a reply that arrives while it is on screen is read', (tester) async {
      await _start(tester, _phone, _two);
      await _tap(tester, _row('m3'));
      gmail.deliver(msg('m4', conversationId: 't', date: _day(7)));
      await _settle(tester);
      expect(_expanded(tester, 'm4'), isTrue);
      expect(_readIds, {'m4'});
    });

    testWidgets('back on screen, the reply shown expanded is read, one collapsed meanwhile is not', (tester) async {
      await _start(tester, _phone, _two);
      await _tap(tester, _row('m3'));
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
      gmail.deliver(msg('m4', conversationId: 't', date: _day(7)));
      await _settle(tester);
      await _tap(tester, _avatar('m4'));
      expect(_expanded(tester, 'm4'), isFalse);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await _settle(tester);
      expect(_readIds, isEmpty, reason: 'its text is not shown');

      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
      gmail.deliver(msg('m5', conversationId: 't', date: _day(8)));
      await _settle(tester);
      expect(_readIds, isEmpty, reason: 'off screen');
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await _settle(tester);
      expect(_readIds, contains('m5'));
    });

    testWidgets('a reply that arrives under another page is read when that page closes', (tester) async {
      await _start(tester, _phone, _two);
      await _tap(tester, _row('m3'));
      unawaited(Routefly.push<void>(routePaths.impostazioni.path));
      await _settle(tester);
      gmail.deliver(msg('m4', conversationId: 't', date: _day(7)));
      await _settle(tester);
      expect(_readIds, isEmpty);
      Navigator.of(tester.element(find.text('Impostazioni').first)).pop();
      await _settle(tester);
      expect(_readIds, {'m4'});
    });

    testWidgets('back on screen, or online, before its messages are there: nothing is read until they show', (
      tester,
    ) async {
      await _start(tester, _phone, (p) {
        p
          ..deliver(msg('m1', conversationId: 't', date: _day(1)))
          ..deliver(msg('m2', conversationId: 't', date: _day(2), isRead: true));
      });
      final held = _HeldConversations(getIt<InboxRepository>());
      await getIt.unregister<InboxRepository>();
      getIt.registerSingleton<InboxRepository>(held);
      await _tap(tester, _row('m2'));
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
      await _settle(tester);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await _settle(tester);
      expect(_message('m1'), findsNothing);
      expect(_readIds, isEmpty);
      h.connectivity.online = true;
      await _settle(tester);
      expect(_readIds, isEmpty);

      held.hold.complete();
      await _settle(tester);
      expect(_expanded(tester, 'm1'), isTrue);
      expect(_readIds, {'m1'});
    });

    testWidgets('off screen, the network coming back does not read a reply that arrived: the opening had worked', (
      tester,
    ) async {
      await _start(tester, _phone, _two);
      await _tap(tester, _row('m3'));
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
      addTearDown(() => tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed));
      gmail.deliver(msg('m4', conversationId: 't', date: _day(7)));
      await _settle(tester);
      h.connectivity.online = true;
      await _settle(tester);
      expect(_readIds, isEmpty);
    });

    testWidgets('opened offline, the older messages come when the network is back, not when it goes', (tester) async {
      await _start(tester, _phone, (p) {
        _two(p);
        p.deliverOutsideWindow(msg('s0', conversationId: 't', date: DateTime.utc(2026, 6), isRead: true));
      });
      gmail.goOffline();
      await _tap(tester, _row('m3'));
      expect(_message('s0'), findsNothing);
      gmail.goOnline();
      h.connectivity.online = false;
      await _settle(tester);
      expect(_message('s0'), findsNothing);
      h.connectivity.online = true;
      await _settle(tester);
      expect(_message('s0'), findsOneWidget);
    });
  });

  group('the body of a message', () {
    testWidgets('missing, it is downloaded when its message shows expanded', (tester) async {
      await _start(tester, _phone, _noBody);
      await _tap(tester, _row('e2'));
      expect(find.text('Corpo di e2'), findsOneWidget);
    });

    testWidgets('not downloaded offline says so; a tap that collapses it does not ask again, one that expands does', (
      tester,
    ) async {
      await _start(tester, _phone, _noBody);
      gmail.goOffline();
      await _tap(tester, _row('e2'));
      final note = find.text('Corpo non disponibile offline');
      expect(note, findsOneWidget);

      gmail.goOnline();
      await _tap(tester, _avatar('e2'));
      expect(_expanded(tester, 'e2'), isFalse);
      final db = getIt<PostinoDatabase>();
      final stored = await tester.runAsync(() => db.select(db.bodies).get());
      expect(stored!.map((b) => b.messageId), isNot(contains('e2')));

      await _tap(tester, _avatar('e2'));
      expect(note, findsNothing);
      expect(find.text('Corpo di e2'), findsOneWidget);
    });

    testWidgets('already here, it is not downloaded again when its message is expanded', (tester) async {
      await _start(tester, _phone, _two);
      await _tap(tester, _row('m3'));
      await _tap(tester, find.text('Venerdì?'));
      expect(_expanded(tester, 'm1'), isTrue);
      expect(find.text('Corpo di m1'), findsOneWidget);
      expect(gmail.bodyCalls, isEmpty);
    });

    testWidgets('on its way, it is not asked again when a reply arrives', (tester) async {
      await _start(tester, _phone, _noBody);
      gmail.holdBody = Completer<void>();
      await _tap(tester, _row('e2'));
      gmail.deliver(msg('m9', conversationId: 't', date: _day(7), isRead: true));
      await _settle(tester);
      expect(_message('m9'), findsOneWidget);
      expect(gmail.bodyCalls.where((id) => id == 'e2'), hasLength(1));
      gmail.holdBody!.complete();
      await _settle(tester);
      expect(find.text('Corpo di e2'), findsOneWidget);
    });

    testWidgets('still coming when the Conversazione closes: nothing breaks', (tester) async {
      await _start(tester, _phone, _noBody);
      gmail.holdBody = Completer<void>();
      await _tap(tester, _row('e2'));
      await _key(tester, LogicalKeyboardKey.escape);
      expect(find.byType(ConversationView), findsNothing);
      gmail.holdBody!.complete();
      await _settle(tester);
      expect(tester.takeException(), isNull);
    });
  });

  group('Rispondi and Inoltra', () {
    for (final (key, subject) in [
      (LogicalKeyboardKey.keyR, 'Re: Altro'),
      (LogicalKeyboardKey.keyA, 'Re: Altro'),
      (LogicalKeyboardKey.keyF, 'Fwd: Altro'),
    ]) {
      _onMac('${key.keyLabel} after passing from one Conversazione to another acts on the one open now, once', (
        tester,
      ) async {
        await _start(tester, _desktop, _two);
        await _tap(tester, _row('m3'));
        await _tap(tester, _row('o1'));
        await tester.sendKeyEvent(key);
        await tester.sendKeyEvent(key);
        await _settle(tester);
        expect(find.byType(PostinoComposerLayout), findsOneWidget);
        expect((await _drafts()).map((d) => d.subject), [subject]);
      });
    }

    testWidgets('l after passing from one Conversazione to another opens the Etichette; closed, its button has the '
        'focus', (tester) async {
      await _start(tester, _desktop, _two);
      await _tap(tester, _row('m3'));
      await _tap(tester, _row('o1'));
      await _key(tester, LogicalKeyboardKey.keyL);
      expect(find.byType(PostinoCheckboxTile), findsWidgets);
      await _key(tester, LogicalKeyboardKey.escape);
      expect(find.byType(PostinoCheckboxTile), findsNothing);
      expect(FocusManager.instance.primaryFocus?.debugLabel, 'Etichette');
    });

    testWidgets('an Etichetta applied before the Account is known is sent at once, with no Annulla', (tester) async {
      await _start(tester, _desktop, _two);
      await getIt.unregister<AccountsRepository>();
      getIt.registerSingleton<AccountsRepository>(_NoAnswerAccounts());
      await _tap(tester, _row('m3'));
      expect(find.byKey(const ValueKey('reply')), findsNothing, reason: 'the bar waits for the Account');
      await _key(tester, LogicalKeyboardKey.keyL);
      await _tap(tester, find.widgetWithText(PostinoCheckboxTile, 'Viaggi'));
      expect(gmail.labelCalls, contains(('m3', 'Label_12', true)));
      expect(find.byType(PostinoSnackbar), findsNothing);
    });

    _onMac('Inoltra of a message that cannot be downloaded says so and makes no Bozza; once it can, it works', (
      tester,
    ) async {
      await _start(tester, _desktop, _noBody);
      gmail.goOffline();
      await _tap(tester, _row('e2'));
      final banner = find.byKey(const ValueKey('forward-unavailable'));
      expect(banner, findsNothing);
      await _tap(tester, find.byKey(const ValueKey('forward')));
      expect(banner, findsOneWidget);
      expect(await _drafts(), isEmpty);

      gmail.goOnline();
      await _tap(tester, find.byKey(const ValueKey('forward')));
      expect(find.byType(PostinoComposerLayout), findsOneWidget);
      expect(await _drafts(), hasLength(1));
    });

    _onMac('the Conversazione closed while the message downloads: no Bozza', (tester) async {
      await _start(tester, _desktop, _noBody);
      gmail.goOffline();
      await _tap(tester, _row('e2'));
      gmail
        ..goOnline()
        ..holdBody = Completer<void>();
      await _tap(tester, find.byKey(const ValueKey('reply')));
      await _key(tester, LogicalKeyboardKey.escape);
      expect(find.byType(ConversationView), findsNothing);
      gmail.holdBody!.complete();
      await _settle(tester);
      expect(await _drafts(), isEmpty);
      expect(tester.takeException(), isNull);
    });
  });

  group('the bars', () {
    final bottom = find.byWidgetPredicate(
      (w) => w is PostinoActionBar && w.placement == PostinoActionBarPlacement.bottom,
    );

    /// Whether the actions of the bar at the top are at its end.
    bool topAtEnd(WidgetTester tester) => tester
        .widgetList<PostinoActionBar>(find.byType(PostinoActionBar))
        .singleWhere((b) => b.placement != PostinoActionBarPlacement.bottom)
        .alignEnd;

    testWidgets('below 900 px: Indietro, and Rispondi in the bar at the bottom', (tester) async {
      await _start(tester, const Size(PostinoSize.breakpointListDetail - 1, 900), _two);
      await _tap(tester, _row('m3'));
      expect(icon(PostinoIcons.arrowLeft), findsOneWidget);
      expect(bottom, findsOneWidget);
      expect(find.descendant(of: bottom, matching: find.byKey(const ValueKey('reply'))), findsOneWidget);
      expect(topAtEnd(tester), isTrue);
    });

    testWidgets('from 900 px on, beside the list: no Indietro, and one bar at the top', (tester) async {
      await _start(tester, const Size(PostinoSize.breakpointListDetail, 900), _two);
      await _tap(tester, _row('m3'));
      expect(_row('m3'), findsOneWidget);
      expect(icon(PostinoIcons.arrowLeft), findsNothing);
      expect(bottom, findsNothing);
      expect(topAtEnd(tester), isFalse);
    });

    final back = find.descendant(of: find.byType(ConversationView), matching: icon(PostinoIcons.arrowLeft));

    testWidgets('beside the results of the search: no Indietro', (tester) async {
      await _start(tester, _desktop, _two);
      await _tap(tester, find.byTooltip('Cerca'));
      await tester.enterText(find.byType(TextField), 'Cena');
      await tester.pump(const Duration(milliseconds: 300));
      await _settle(tester);
      await _tap(tester, _row('m3').hitTestable());
      expect(find.byType(ConversationView), findsOneWidget);
      expect(back, findsNothing);
    });

    testWidgets('beside the list of a section: no Indietro', (tester) async {
      await _start(tester, _desktop, _two);
      openSection(InboxSection.read);
      await _settle(tester);
      await _tap(tester, _row('m3').hitTestable());
      expect(find.byType(ConversationView), findsOneWidget);
      expect(back, findsNothing);
    });

    testWidgets('alone in a wide window it keeps Indietro', (tester) async {
      await _start(tester, _desktop, _two);
      await tester.pumpWidget(
        TranslationProvider(
          child: MaterialApp(
            theme: PostinoTheme.light(),
            home: ConversationView(
              accountId: 'a1',
              conversationId: 't',
              alone: true,
              onBack: () {},
              onOpenDraft: (_) {},
            ),
          ),
        ),
      );
      await _settle(tester);
      expect(icon(PostinoIcons.arrowLeft), findsOneWidget);
    });
  });

  testWidgets(
    'off screen, expanding a read message does not read the unread one that arrived; expanding that one does',
    (tester) async {
      tester.view
        ..physicalSize = const Size(390, 844)
        ..devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final h = await Harness.create();
      final gmail = await h.addAccount('a1');
      gmail
        ..deliver(msg('m1', conversationId: 't', snippet: 'Venerdì?', date: _day(1), isRead: true))
        ..deliver(msg('m2', conversationId: 't', date: _day(2), isRead: true))
        ..deliver(msg('m3', conversationId: 't', date: _day(3)));
      LocaleSettings.setLocaleSync(AppLocale.it);
      await tester.pumpWidget(TranslationProvider(child: const PostinoApp()));
      // Routefly keeps the last navigation in statics.
      unawaited(Routefly.navigate(routePaths.posta.path));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('row-a1-m3')));
      await tester.pumpAndSettle();
      List<(String, bool)> readCalls() => [for (final (ids, read) in gmail.readCalls) (ids.join(','), read)];
      expect(readCalls(), [('m3', true)]);

      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
      gmail.deliver(msg('m4', conversationId: 't', date: _day(7)));
      await tester.pumpAndSettle();
      expect(_expanded(tester, 'm4'), isTrue);
      expect(readCalls(), isNot(contains(('m4', true))), reason: 'off screen: still unread');

      await tester.tap(find.text('Venerdì?'));
      await tester.pumpAndSettle();
      expect(_expanded(tester, 'm1'), isTrue);
      expect(readCalls(), isNot(contains(('m4', true))), reason: 'the message tapped was already read');

      final avatar = find.descendant(of: _message('m4'), matching: find.byType(PostinoAvatar));
      // Collapsed and expanded again, the unread one is read by the opening.
      await tester.tap(avatar);
      await tester.pumpAndSettle();
      expect(_expanded(tester, 'm4'), isFalse);
      expect(readCalls(), isNot(contains(('m4', true))));
      await tester.tap(avatar);
      await tester.pumpAndSettle();
      expect(_expanded(tester, 'm4'), isTrue);
      expect(readCalls(), contains(('m4', true)));
    },
  );

  testWidgets('the thread fades in once it is there, from nothing to whole (#283)', (tester) async {
    final seen = (await _openAndWatch(tester)).nonNulls.toList();
    expect(seen.first, lessThan(1), reason: 'it does not pop in');
    expect(seen.any((o) => o > 0 && o < 1), isTrue, reason: 'half way it is partly there');
    expect(_threadOpacity(tester), 1);
  });

  testWidgets('with reduced motion the thread is there at once', (tester) async {
    final seen = (await _openAndWatch(tester, reduced: true)).nonNulls.toList();
    expect(seen, isNotEmpty);
    expect(seen, everyElement(1));
  });
}

/// The mail of [real], whose Conversazioni answer only once [hold] completes: a slow database.
class _HeldConversations(final InboxRepository real) extends Fake implements InboxRepository {
  final hold = Completer<void>();

  @override
  Stream<List<ConversationMessage>> watchConversation(String accountId, String conversationId, {String? view}) async* {
    await hold.future;
    yield* real.watchConversation(accountId, conversationId, view: view);
  }

  @override
  Stream<List<Label>> watchLabels(String accountId) => real.watchLabels(accountId);

  @override
  Stream<List<Conflict>> watchConflicts({String? accountId}) => real.watchConflicts(accountId: accountId);

  @override
  Stream<List<DraftConflict>> watchDraftConflicts({String? accountId}) =>
      real.watchDraftConflicts(accountId: accountId);
}

/// The Accounts not read from the database yet.
class _NoAnswerAccounts() extends Fake implements AccountsRepository {
  @override
  Stream<List<Account>> watchAccounts() => StreamController<List<Account>>().stream;
}

/// The opacity of the thread's fade-in (#283) at this frame; null while the thread is not there.
double? _threadOpacity(WidgetTester tester) {
  final thread = find.byKey(const ValueKey('thread'));
  if (thread.evaluate().isEmpty) return null;
  final fade = find.ancestor(of: thread, matching: find.byType(FadeTransition)).first;
  return tester.widget<FadeTransition>(fade).opacity.value;
}

/// Opens a Conversazione beside the list and returns the thread's opacity at each frame of the opening.
Future<List<double?>> _openAndWatch(WidgetTester tester, {bool reduced = false}) async {
  tester.view
    ..physicalSize = const Size(1200, 844)
    ..devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  if (reduced) {
    tester.platformDispatcher.accessibilityFeaturesTestValue = const FakeAccessibilityFeatures(disableAnimations: true);
    addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
  }
  final h = await Harness.create();
  (await h.addAccount('a1')).deliver(msg('m1', conversationId: 't', date: _day(1)));
  LocaleSettings.setLocaleSync(AppLocale.it);
  await tester.pumpWidget(TranslationProvider(child: const PostinoApp()));
  unawaited(Routefly.navigate(routePaths.posta.path));
  await tester.pumpAndSettle();
  await tester.tap(find.byKey(const ValueKey('row-a1-m1')));
  final seen = <double?>[];
  for (var i = 0; i < 30; i++) {
    await tester.pump(const Duration(milliseconds: 16));
    seen.add(_threadOpacity(tester));
  }
  await tester.pumpAndSettle();
  return seen;
}
