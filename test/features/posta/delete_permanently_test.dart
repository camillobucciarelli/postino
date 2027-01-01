// Elimina definitivamente nel Cestino (#378): al posto di Elimina nella barra, nel menu della riga e con `#`, sempre con
// una conferma che parte da Annulla e senza Annulla dopo. Fuori dal Cestino nulla cambia.
import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/gestures.dart' show kSecondaryButton;
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:postino/app/route_paths.dart';
import 'package:postino/core/data/sync_engine.dart';
import 'package:postino/core/domain/mail_action.dart';
import 'package:postino/core/domain/message.dart';
import 'package:postino/core/domain/model_download.dart';
import 'package:postino/core/domain/result.dart';
import 'package:postino/core/domain/swipe_actions.dart';
import 'package:postino/design_system/design_system.dart';
import 'package:postino/features/posta/presentation/conversation_view.dart';
import 'package:postino/features/posta/presentation/swipe_view.dart';
import 'package:postino/i18n/strings.g.dart';
import 'package:postino/main.dart';
import 'package:routefly/routefly.dart';

import '../../support/fake_mail_provider.dart';
import '../../support/fake_model_download.dart';
import '../../support/harness.dart';

const _title = 'Eliminare definitivamente questa Conversazione?';
const _done = 'Conversazione eliminata definitivamente';
const _desktop = Size(1600, 900);
const _phone = Size(500, 900);

late FakeMailProvider gmail;

DateTime _day(int d) => DateTime.utc(2026, 10, d, 9);

/// The Cestino, newest first: t (m1, with the reply m0 in the posta in arrivo), u (m2), v (m3); in the posta in arrivo i1.
Future<void> _start(WidgetTester tester, {Size size = _desktop, String view = trashLabelId}) async {
  tester.view
    ..physicalSize = size
    ..devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final h = await Harness.create();
  await getIt.unregister<ModelDownload>();
  getIt.registerSingleton<ModelDownload>(FakeModelDownload());
  const trash = [trashLabelId];
  gmail = (await h.addAccount('a1'))
    ..deliver(msg('m1', conversationId: 't', subject: 'Cena', isRead: true, date: _day(9), labelIds: trash))
    ..deliver(msg('m0', conversationId: 't', subject: 'Cena', isRead: true, date: _day(1)))
    ..deliver(msg('m2', conversationId: 'u', subject: 'Pranzo', isRead: true, date: _day(8), labelIds: trash))
    ..deliver(msg('m3', conversationId: 'v', subject: 'Merenda', isRead: true, date: _day(7), labelIds: trash))
    ..deliver(msg('i1', conversationId: 'i', subject: 'Colazione', isRead: true, date: _day(6)));
  await getIt<SyncEngine>().syncAll();
  LocaleSettings.setLocaleSync(AppLocale.it);
  await tester.pumpWidget(TranslationProvider(child: const PostinoApp()));
  unawaited(Routefly.navigate(labelPath('a1', view)));
  await _settle(tester);
}

/// Bounded pumps, never pumpAndSettle once a Snackbar shows.
Future<void> _settle(WidgetTester tester) async {
  for (var i = 0; i < 8; i++) {
    await tester.pump(const Duration(milliseconds: 100));
    await tester.runAsync(pumpEventQueue);
  }
}

/// A sync, with the app on screen: its streams need the frames, so it is not awaited.
Future<void> _sync(WidgetTester tester) async {
  unawaited(getIt<SyncEngine>().syncAll());
  await _settle(tester);
}

Future<void> _tap(WidgetTester tester, Finder f, {int buttons = 1}) async {
  await tester.tap(f, buttons: buttons);
  await _settle(tester);
}

Future<void> _key(WidgetTester tester, LogicalKeyboardKey key) async {
  await tester.sendKeyEvent(key);
  await _settle(tester);
}

/// `#`, as Maiusc+3 types it.
Future<void> _hash(WidgetTester tester) async {
  await tester.sendKeyDownEvent(LogicalKeyboardKey.shiftLeft);
  await tester.sendKeyEvent(LogicalKeyboardKey.digit3, character: '#');
  await tester.sendKeyUpEvent(LogicalKeyboardKey.shiftLeft);
  await _settle(tester);
}

Finder _row(String latest) => find.byKey(ValueKey('row-a1-$latest'));
Finder _button(String label) => find.widgetWithText(PostinoButton, label);

/// The button of the bar; after a touch its tooltip has no shortcut.
final _barButton = find.byTooltip(RegExp(r'^Elimina definitivamente( · #)?$'));

FocusNode _focusOf(WidgetTester tester, String latest) => tester.widget<PostinoMessageTile>(_row(latest)).focusNode!;

Future<void> _focusRow(WidgetTester tester, String latest) async {
  _focusOf(tester, latest).requestFocus();
  await _settle(tester);
}

/// The Conversazione open; null with none.
String? _open(WidgetTester tester) =>
    tester.widgetList<ConversationView>(find.byType(ConversationView)).firstOrNull?.conversationId;

List<String> _deleted() => [
  for (final (id, action, _) in gmail.actionCalls)
    if (action is DeletePermanently) id,
];

/// Nothing was deleted, and the dialog is closed.
void _nothingDone() {
  expect(find.text(_title), findsNothing);
  expect(find.text(_done), findsNothing);
  expect(gmail.actionCalls, isEmpty);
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
  _onMac('the bar: confirmed, only its messages in the Cestino go, the next Conversazione opens, no Annulla', (
    tester,
  ) async {
    await _start(tester);
    await _tap(tester, _row('m1'));
    expect(find.byTooltip('Elimina definitivamente · #'), findsOneWidget);
    expect(find.bySemanticsLabel('Elimina definitivamente'), findsOneWidget);
    expect(tester.getSize(_barButton).shortestSide, greaterThanOrEqualTo(PostinoSize.touchTargetAndroid));

    await _tap(tester, _barButton);
    expect(find.text(_title), findsOneWidget);
    expect(
      find.text('I suoi messaggi nel Cestino spariscono anche dal Provider. Non si può annullare.'),
      findsOneWidget,
    );
    expect(gmail.actionCalls, isEmpty, reason: 'nothing before the confirmation');

    await _tap(tester, _button('Elimina'));
    expect(_deleted(), ['m1']);
    expect(gmail.has('m0'), isTrue);
    expect(_row('m1'), findsNothing);
    expect(_open(tester), 'u');
    expect(find.text(_done), findsOneWidget);
    expect(_button('Annulla'), findsNothing);
    expect(
      tester.getSemantics(find.byType(PostinoSnackbar)).getSemanticsData().flagsCollection.isLiveRegion,
      isTrue,
      reason: 'announced, as the other Azioni',
    );
  });

  _onMac('the bar: Annulla deletes nothing and gives the focus back', (tester) async {
    await _start(tester);
    await _tap(tester, _row('m1'));
    final button = Focus.of(tester.element(find.descendant(of: _barButton, matching: find.byType(PostinoIcon))))
      ..requestFocus();
    await _settle(tester);
    await _tap(tester, _barButton);
    await _tap(tester, _button('Annulla'));
    _nothingDone();
    expect(_open(tester), 't');
    expect(button.hasFocus, isTrue);
  });

  _onMac('`#` on the row: Invio right away and Esc cancel and close, the focus is back on the row', (tester) async {
    await _start(tester);
    await _focusRow(tester, 'm2');
    await _hash(tester);
    final focused = FocusManager.instance.primaryFocus!.context!;
    expect(
      find.ancestor(of: find.text('Annulla'), matching: find.byElementPredicate((e) => identical(e, focused))),
      findsOneWidget,
      reason: 'the focus starts on «Annulla»',
    );
    for (final key in [LogicalKeyboardKey.enter, LogicalKeyboardKey.escape]) {
      await _key(tester, key);
      _nothingDone();
      expect(_row('m2'), findsOneWidget);
      expect(_focusOf(tester, 'm2').hasFocus, isTrue, reason: '$key');
      if (key == LogicalKeyboardKey.enter) await _hash(tester);
    }
  });

  _onMac('`#` held or pressed again over the dialog does not confirm it', (tester) async {
    await _start(tester);
    await _focusRow(tester, 'm2');
    await _hash(tester);
    await _hash(tester);
    expect(find.text(_title), findsOneWidget);
    await _key(tester, LogicalKeyboardKey.escape);
    _nothingDone();
  });

  _onMac('`#` on the row, confirmed from the keyboard: the focus goes to the next one', (tester) async {
    await _start(tester);
    await _focusRow(tester, 'm2');
    await _hash(tester);
    await _key(tester, LogicalKeyboardKey.tab);
    await _key(tester, LogicalKeyboardKey.enter);
    expect(_deleted(), ['m2']);
    expect(_row('m2'), findsNothing);
    expect(_focusOf(tester, 'm3').hasFocus, isTrue);
  });

  _onMac('`#` in the open Conversazione asks too', (tester) async {
    await _start(tester, size: _phone);
    await _tap(tester, _row('m2'));
    expect(_open(tester), 'u');
    await _hash(tester);
    await _key(tester, LogicalKeyboardKey.escape);
    _nothingDone();
    expect(_open(tester), 'u', reason: 'Esc closed the dialog only');

    await _hash(tester);
    await _tap(tester, _button('Elimina'));
    expect(_deleted(), ['m2']);
    expect(_open(tester), 'v');
  });

  _onMac('the last one of the Cestino: the Conversazione closes on the empty list', (tester) async {
    await _start(tester, size: _phone);
    gmail
      ..removeRemotely('m1')
      ..removeRemotely('m2');
    await _sync(tester);
    await _tap(tester, _row('m3'));
    await _hash(tester);
    await _tap(tester, _button('Elimina'));
    expect(_open(tester), isNull);
    expect(_row('m3'), findsNothing);
  });

  for (final (name, size) in [('one pane', _phone), ('two panes', _desktop)]) {
    _onMac('the row menu, $name: Annulla gives the focus back to the row, Elimina deletes', (tester) async {
      await _start(tester, size: size);
      await _focusRow(tester, 'm2');
      await _tap(tester, _row('m2'), buttons: kSecondaryButton);
      expect(find.text('Elimina'), findsNothing);
      await _tap(tester, find.text('Elimina definitivamente'));
      await _tap(tester, _button('Annulla'));
      _nothingDone();
      expect(_focusOf(tester, 'm2').hasFocus, isTrue);

      await _tap(tester, _row('m2'), buttons: kSecondaryButton);
      await _tap(tester, find.text('Elimina definitivamente'));
      await _tap(tester, _button('Elimina'));
      expect(_deleted(), ['m2']);
      expect(_row('m2'), findsNothing);
      expect(find.text(_done), findsOneWidget);
    });
  }

  _onMac('the row menu of the Conversazione open beside the list asks once, and the next one opens', (tester) async {
    await _start(tester);
    await _tap(tester, _row('m1'));
    await _tap(tester, _row('m1'), buttons: kSecondaryButton);
    await _tap(tester, find.text('Elimina definitivamente'));
    expect(find.text(_title), findsOneWidget);
    await _tap(tester, _button('Elimina'));
    expect(find.text(_title), findsNothing);
    expect(_deleted(), ['m1']);
    expect(_open(tester), 'u');
  });

  _onMac('refused by the Provider, the Conversazione is back in the list', (tester) async {
    await _start(tester);
    gmail.purgeFailure = const RejectedFailure('refused');
    await _focusRow(tester, 'm2');
    await _hash(tester);
    await _tap(tester, _button('Elimina'));
    expect(_row('m2'), findsOneWidget);
  });

  _onMac('offline it goes at once here, and the voce waits', (tester) async {
    await _start(tester);
    gmail.goOffline();
    await _focusRow(tester, 'm2');
    await _hash(tester);
    await _tap(tester, _button('Elimina'));
    expect(_row('m2'), findsNothing);
    expect(gmail.has('m2'), isTrue);

    gmail.goOnline();
    await _sync(tester);
    expect(gmail.has('m2'), isFalse);
  });

  _onMac('in the Ricerca from the Cestino: the same, and the result goes', (tester) async {
    await _start(tester);
    await _tap(tester, find.byTooltip('Cerca'));
    await tester.enterText(find.byType(EditableText), 'pranzo');
    await tester.pump(const Duration(milliseconds: 200));
    await _settle(tester);
    await _tap(tester, _row('m2').last);
    await _tap(tester, _barButton.last);
    await _tap(tester, _button('Annulla'));
    _nothingDone();
    await _tap(tester, _barButton.last);
    await _tap(tester, _button('Elimina'));
    expect(_deleted(), ['m2']);
    expect(find.text('Nessun risultato'), findsOneWidget);
  });

  testWidgets('never what a swipe does, whatever the Impostazioni bind to it', (tester) async {
    LocaleSettings.setLocaleSync(AppLocale.it);
    late BuildContext context;
    await tester.pumpWidget(
      TranslationProvider(
        child: Builder(
          builder: (c) {
            context = c;
            return const SizedBox();
          },
        ),
      ),
    );
    for (final choice in SwipeAction.values) {
      for (final view in [trashLabelId, inboxLabelId, null]) {
        expect(
          swipeView(context, choice, starred: false, read: false, view: view).action,
          isNot(isA<DeletePermanently>()),
          reason: '$choice in $view',
        );
      }
    }
  });

  _onMac('outside the Cestino: Elimina as before, with its Annulla and no question', (tester) async {
    await _start(tester, view: inboxLabelId);
    await _tap(tester, _row('i1'), buttons: kSecondaryButton);
    expect(find.text('Elimina definitivamente'), findsNothing);
    await _key(tester, LogicalKeyboardKey.escape);
    await _tap(tester, _row('i1'));
    expect(_barButton, findsNothing);
    await _tap(tester, find.byTooltip('Elimina · #'));
    expect(find.text(_title), findsNothing);
    expect(find.text('Conversazione spostata nel Cestino'), findsOneWidget);
    expect(_button('Annulla'), findsOneWidget);
  });

  _onMac('the texts hold at 200%', (tester) async {
    await _start(tester, size: const Size(360, 740));
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await _settle(tester);
    await _tap(tester, _row('m2'));
    await _tap(tester, _barButton);
    expect(tester.takeException(), isNull);
    await _tap(tester, _button('Elimina'));
    expect(_deleted(), ['m2']);
  });
}
