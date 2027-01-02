// Svuota Cestino (#378): il pulsante sopra la lista del Cestino, la conferma che parte da Annulla, l'avanzamento, l'esito.
import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:postino/app/route_paths.dart';
import 'package:postino/core/data/mail_store.dart';
import 'package:postino/core/data/sync_engine.dart';
import 'package:postino/core/domain/account.dart';
import 'package:postino/core/domain/mail_action.dart';
import 'package:postino/core/domain/message.dart';
import 'package:postino/core/domain/model_download.dart';
import 'package:postino/core/domain/result.dart';
import 'package:postino/design_system/design_system.dart';
import 'package:postino/features/impostazioni/presentation/settings_index_view.dart';
import 'package:postino/features/posta/presentation/conversation_view.dart';
import 'package:postino/features/posta/presentation/search_screen.dart';
import 'package:postino/i18n/strings.g.dart';
import 'package:postino/main.dart';
import 'package:routefly/routefly.dart';

import '../../support/fake_mail_provider.dart';
import '../../support/fake_model_download.dart';
import '../../support/harness.dart';

const _done = 'Cestino svuotato';
const _interrupted = 'Il Cestino non è del tutto vuoto. Riprova.';
const _offline = 'Serve la connessione per svuotare il Cestino.';
const _desktop = Size(1600, 900);
const _phone = Size(360, 740);

late Harness h;
late FakeMailProvider gmail;

DateTime _day(int d) => DateTime.utc(2026, 10, d, 9);

/// The Cestino, newest first: u (m2), v (m3), w (m4); in the posta in arrivo i1.
Future<void> _start(WidgetTester tester, {Size size = _desktop, String view = trashLabelId}) async {
  tester.view
    ..physicalSize = size
    ..devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  h = await Harness.create();
  await getIt.unregister<ModelDownload>();
  getIt.registerSingleton<ModelDownload>(FakeModelDownload());
  const trash = [trashLabelId];
  gmail = (await h.addAccount('a1'))
    ..deliver(msg('m2', conversationId: 'u', subject: 'Pranzo', isRead: true, date: _day(8), labelIds: trash))
    ..deliver(msg('m3', conversationId: 'v', subject: 'Merenda', isRead: true, date: _day(7), labelIds: trash))
    ..deliver(msg('m4', conversationId: 'w', subject: 'Cena', isRead: true, date: _day(6), labelIds: trash))
    ..deliver(msg('i1', conversationId: 'i', subject: 'Colazione', isRead: true, date: _day(5)));
  await getIt<SyncEngine>().syncAll();
  LocaleSettings.setLocaleSync(AppLocale.it);
  await tester.pumpWidget(TranslationProvider(child: const PostinoApp()));
  await _go(tester, view);
}

Future<void> _go(WidgetTester tester, String view) async {
  unawaited(Routefly.navigate(labelPath('a1', view)));
  await _settle(tester);
}

/// Bounded pumps, never pumpAndSettle once a Snackbar or a spinner shows.
Future<void> _settle(WidgetTester tester) async {
  for (var i = 0; i < 10; i++) {
    await tester.pump(const Duration(milliseconds: 100));
    await tester.runAsync(pumpEventQueue);
  }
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
Finder _button(String label) => find.widgetWithText(PostinoButton, label);
final _svuota = _button('Svuota Cestino');
final _confirm = _button('Svuota');
final _dialog = find.textContaining('Svuotare il Cestino di');

bool _enabled(WidgetTester tester) => tester.widget<PostinoButton>(_svuota).onPressed != null;

/// Whether the focus is in [f].
bool _focused(WidgetTester tester, Finder f) {
  final focused = FocusManager.instance.primaryFocus!.context!;
  return find.ancestor(of: find.byElementPredicate((e) => identical(e, focused)), matching: f).evaluate().isNotEmpty;
}

String? _open(WidgetTester tester) =>
    tester.widgetList<ConversationView>(find.byType(ConversationView)).firstOrNull?.conversationId;

/// Keeps the Provider from answering the first deletion until completed.
Completer<void> _held() {
  final hold = Completer<void>();
  gmail.onPurge = (n) => n == 1 ? hold.future : Future.value();
  return hold;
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
  for (final (name, size) in [('one pane', _phone), ('two panes', _desktop)]) {
    _onMac('$name: asked, confirmed, the Cestino is empty, the outcome is told and the button goes', (tester) async {
      await _start(tester, size: size);
      expect(
        tester.getBottomLeft(_svuota).dy,
        lessThanOrEqualTo(tester.getTopLeft(_row('m2')).dy),
        reason: 'above the list',
      );
      expect(
        tester.getSemantics(find.descendant(of: _svuota, matching: find.byType(Text))),
        isSemantics(label: 'Svuota Cestino', isButton: true, isEnabled: true, isFocusable: true, hasTapAction: true),
      );
      await _tap(tester, _svuota);
      expect(find.text('Svuotare il Cestino di a1@example.com?'), findsOneWidget);
      expect(
        find.text(
          'Tutti i messaggi nel Cestino vengono eliminati per sempre, anche quelli più vecchi che Postino non mostra. '
          'Non si può annullare.',
        ),
        findsOneWidget,
      );
      expect(gmail.trashCalls, 0, reason: 'nothing before the confirmation');
      await _tap(tester, _confirm);
      expect(
        [
          for (final id in ['m2', 'm3', 'm4', 'i1']) gmail.has(id),
        ],
        [false, false, false, true],
      );
      expect(_row('m2'), findsNothing);
      expect(find.text(_done), findsOneWidget);
      expect(_button('Annulla'), findsNothing);
      expect(tester.getSemantics(find.byType(PostinoSnackbar)).getSemanticsData().flagsCollection.isLiveRegion, isTrue);
      expect(_svuota, findsNothing);
    });
  }

  _onMac('the focus starts on Annulla: Invio and Esc empty nothing and give it back to the button', (tester) async {
    await _start(tester);
    tester.widget<PostinoButton>(_svuota).focusNode!.requestFocus();
    await _settle(tester);
    for (final key in [LogicalKeyboardKey.enter, LogicalKeyboardKey.escape]) {
      await _key(tester, LogicalKeyboardKey.enter);
      expect(_focused(tester, _button('Annulla')), isTrue);
      await _key(tester, key);
      expect(_dialog, findsNothing);
      expect(_focused(tester, _svuota), isTrue, reason: '$key');
    }
    expect(gmail.trashCalls, 0);
  });

  _onMac('from the keyboard: Tab reaches it before the list, and after an empty Cestino goes on from there', (
    tester,
  ) async {
    await _start(tester);
    final order = <String>[];
    for (var i = 0; i < 40 && order.length < 2; i++) {
      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      await tester.pump();
      if (_focused(tester, _svuota)) order.add('button');
      if (_focused(tester, _row('m2'))) order.add('list');
    }
    expect(order, ['button', 'list']);

    await tester.sendKeyDownEvent(LogicalKeyboardKey.shiftLeft);
    await tester.sendKeyEvent(LogicalKeyboardKey.tab);
    await tester.sendKeyUpEvent(LogicalKeyboardKey.shiftLeft);
    await _settle(tester);
    expect(_focused(tester, _svuota), isTrue);
    await _key(tester, LogicalKeyboardKey.enter);
    await _key(tester, LogicalKeyboardKey.tab);
    await _key(tester, LogicalKeyboardKey.enter);
    expect(find.text(_done), findsOneWidget);
    // Still in the page, above the list: Tab finds a control and the shortcuts answer.
    expect(FocusManager.instance.primaryFocus!.debugLabel, 'Cestino');
    await _key(tester, LogicalKeyboardKey.tab);
    expect(FocusManager.instance.primaryFocus!.debugLabel, isNot('Cestino'));
  });

  _onMac('after an empty Cestino the shortcuts still answer: `/` opens the Ricerca', (tester) async {
    await _start(tester);
    await _tap(tester, _svuota);
    await _tap(tester, _confirm);
    expect(FocusManager.instance.primaryFocus!.debugLabel, 'Cestino');
    expect(find.byType(SearchScreen), findsNothing);
    await tester.sendKeyEvent(LogicalKeyboardKey.slash, character: '/');
    await _settle(tester);
    expect(find.byType(SearchScreen), findsOneWidget);
  });

  _onMac('while it empties: the progress, no second press, also when the view is left and opened again', (
    tester,
  ) async {
    await _start(tester);
    final hold = _held();
    await _tap(tester, _svuota);
    await _tap(tester, _confirm);
    void running() {
      expect(_enabled(tester), isFalse);
      expect(find.bySemanticsLabel('Svuotamento del Cestino in corso…'), findsOneWidget);
    }

    running();
    await tester.tap(_svuota, warnIfMissed: false);
    await _settle(tester);
    expect(_dialog, findsNothing);
    await _go(tester, inboxLabelId);
    expect(_svuota, findsNothing);
    await _go(tester, trashLabelId);
    running();

    await _go(tester, inboxLabelId);
    hold.complete();
    await _settle(tester);
    expect(gmail.trashCalls, 2, reason: 'one run: its first and its last look');
    expect(find.text(_done), findsOneWidget, reason: 'told also out of the Cestino');
  });

  _onMac('interrupted: what is left stays, and it can be pressed again', (tester) async {
    await _start(tester);
    gmail.purgeBatchFailure = (n) => n == 2 ? const RejectedFailure('no') : null;
    await _tap(tester, _svuota);
    await _tap(tester, _confirm);
    expect(find.text(_interrupted), findsOneWidget);
    expect(find.text(_done), findsNothing);
    expect(find.byType(PostinoMessageTile), findsOneWidget);
    expect(_enabled(tester), isTrue);
    await _key(tester, LogicalKeyboardKey.tab);
    expect(_focused(tester, _svuota), isTrue, reason: 'the focus stayed just before it');

    gmail.purgeBatchFailure = null;
    await _tap(tester, _button('Chiudi'));
    await _tap(tester, _svuota);
    await _tap(tester, _confirm);
    expect(find.text(_done), findsOneWidget);
  });

  _onMac('an Annulla on screen is not taken away by the outcome', (tester) async {
    await _start(tester);
    final hold = _held();
    await _tap(tester, _svuota);
    await _tap(tester, _confirm);
    await _go(tester, inboxLabelId);
    await _tap(tester, _row('i1'));
    await _tap(tester, find.byTooltip(RegExp('^Archivia')));
    expect(_button('Annulla'), findsOneWidget);
    hold.complete();
    await _settle(tester);
    expect(_button('Annulla'), findsOneWidget);
  });

  _onMac('offline: disabled, out of Tab, with the reason to read', (tester) async {
    await _start(tester);
    h.connectivity.online = false;
    await _settle(tester);
    expect(_enabled(tester), isFalse);
    expect(find.text(_offline), findsOneWidget);
    expect(find.bySemanticsLabel(_offline), findsOneWidget);
    expect(find.ancestor(of: find.text(_offline), matching: find.byType(PostinoSelectable)), findsOneWidget);

    h.connectivity.online = true;
    await _settle(tester);
    expect(_enabled(tester), isTrue);
    expect(find.text(_offline), findsNothing);
  });

  _onMac('an Account Da ricollegare: disabled, and it says so', (tester) async {
    await _start(tester);
    await tester.runAsync(() => getIt<MailStore>().setStatus('a1', AccountStatus.daRicollegare));
    await _settle(tester);
    expect(_enabled(tester), isFalse);
    expect(
      find.descendant(of: find.byKey(const ValueKey('empty-trash')), matching: find.text('Da ricollegare')),
      findsOneWidget,
    );
  });

  _onMac('only in the Cestino, only with something in it, never in the Ricerca', (tester) async {
    await _start(tester, view: inboxLabelId);
    expect(_svuota, findsNothing);
    unawaited(Routefly.navigate('/posta'));
    await _settle(tester);
    expect(_svuota, findsNothing);
    await _go(tester, snoozedLabelId);
    expect(_svuota, findsNothing);

    await _go(tester, trashLabelId);
    expect(_svuota, findsOneWidget);
    await _tap(tester, find.byTooltip('Cerca'));
    await tester.enterText(find.byType(EditableText), 'pranzo');
    await _settle(tester);
    expect(_row('m2').hitTestable(), findsOneWidget);
    expect(_svuota.hitTestable(), findsNothing);
    await _key(tester, LogicalKeyboardKey.escape);
    await _key(tester, LogicalKeyboardKey.escape);

    for (final id in ['m2', 'm3', 'm4']) {
      gmail.removeRemotely(id);
    }
    unawaited(getIt<SyncEngine>().syncAll());
    await _settle(tester);
    expect(_svuota, findsNothing);
  });

  group('the open Conversazione', () {
    for (final (name, size) in [('beside the list', _desktop), ('over it', _phone)]) {
      _onMac('$name closes when its messages are gone', (tester) async {
        await _start(tester, size: size);
        final hold = _held();
        await _tap(tester, _svuota);
        await _tap(tester, _confirm);
        await _tap(tester, _row('m3'));
        expect(_open(tester), 'v');
        hold.complete();
        await _settle(tester);
        expect(_open(tester), isNull);
        expect(Routefly.currentUri.path, labelPath('a1', trashLabelId));
      });
    }

    _onMac('stays when its messages do: restored meanwhile, another keeps its place', (tester) async {
      await _start(tester);
      gmail.onPurge = (n) async {
        if (n == 1) gmail.changeElsewhere('m4', placementAttribute, Placement.trash);
      };
      gmail.purgeBatchFailure = (n) => n == 2 ? const RejectedFailure('no') : null;
      await _tap(tester, _row('m4'));
      await _tap(tester, _svuota);
      await _tap(tester, _confirm);
      expect(find.text(_interrupted), findsOneWidget);
      expect(_open(tester), 'w');
    });

    _onMac('gone while it fades out behind another one just opened: that one stays', (tester) async {
      await _start(tester);
      await _tap(tester, _row('m3'));
      gmail.removeRemotely('m3', signal: false);
      await tester.tap(_row('m2'));
      await tester.pump();
      unawaited(getIt<SyncEngine>().syncAll());
      for (var i = 0; i < 20; i++) {
        await tester.runAsync(pumpEventQueue);
        await tester.pump(const Duration(milliseconds: 1));
      }
      expect(await tester.runAsync(() => getIt<MailStore>().hasMessage('a1', 'm3')), isFalse);
      expect(_open(tester), 'v', reason: 'still fading out');
      await _settle(tester);
      expect(_open(tester), 'u');
    });

    _onMac('under the Impostazioni it closes once they do, without taking them away', (tester) async {
      await _start(tester);
      final hold = _held();
      await _tap(tester, _svuota);
      await _tap(tester, _confirm);
      await _tap(tester, _row('m3'));
      unawaited(Routefly.push<Object?>(routePaths.impostazioni.path));
      await _settle(tester);
      hold.complete();
      await _settle(tester);
      expect(find.byType(SettingsIndexView).hitTestable(), findsOneWidget);
      expect(find.byType(ConversationView, skipOffstage: false), findsOneWidget, reason: 'it waits');
      Routefly.pop<Object?>(tester.element(find.byType(SettingsIndexView)));
      await _settle(tester);
      expect(_open(tester), isNull);
      expect(Routefly.currentUri.path, labelPath('a1', trashLabelId));
    });

    _onMac('in the Ricerca in the Cestino closes too', (tester) async {
      await _start(tester);
      final hold = _held();
      await _tap(tester, _svuota);
      await _tap(tester, _confirm);
      await _tap(tester, find.byTooltip('Cerca'));
      await tester.enterText(find.byType(EditableText), 'merenda');
      await _settle(tester);
      await _tap(tester, _row('m3').last);
      expect(_open(tester), 'v');
      hold.complete();
      await _settle(tester);
      expect(_open(tester), isNull);
      expect(find.text('Nessun risultato'), findsOneWidget);
    });
  });

  testWidgets('on the phone at 200%: nothing overflows, 48 dp, in every state', (tester) async {
    await _start(tester, size: _phone);
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await _settle(tester);
    expect(tester.getSize(_svuota).shortestSide, greaterThanOrEqualTo(48));
    h.connectivity.online = false;
    await _settle(tester);
    expect(tester.takeException(), isNull);
    final reason = tester.getRect(find.text(_offline));
    expect(reason.left, greaterThanOrEqualTo(0));
    expect(reason.right, lessThanOrEqualTo(_phone.width));
    h.connectivity.online = true;
    await _settle(tester);
    final hold = _held();
    await _tap(tester, _svuota);
    await _tap(tester, _confirm);
    expect(tester.takeException(), isNull);
    hold.complete();
    await _settle(tester);
    expect(find.text(_done), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('at 100% too the target is 48 dp on the phone', (tester) async {
    await _start(tester, size: _phone);
    expect(tester.getSize(_svuota).shortestSide, greaterThanOrEqualTo(48));
  });

  testWidgets('the English texts', (tester) async {
    await _start(tester);
    LocaleSettings.setLocaleSync(AppLocale.en);
    addTearDown(() => LocaleSettings.setLocaleSync(AppLocale.it));
    await _settle(tester);
    await _tap(tester, _button('Empty Trash'));
    expect(find.text('Empty the Trash of a1@example.com?'), findsOneWidget);
    await _tap(tester, _button('Empty'));
    expect(find.text('Trash emptied'), findsOneWidget);
  });
}
