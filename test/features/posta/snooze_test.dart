// Posticipa (#443) in the app: from the row (menu, swipe, `b`), from the open Conversazione and from the Sessione di
// smistamento, with its picker; Posticipati in the drawer; the sign of a Conversazione that came back; Annulla.
import 'dart:async';

import 'package:flutter/gestures.dart' show kSecondaryButton;
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:postino/app/route_paths.dart';
import 'package:postino/core/data/mail_store.dart';
import 'package:postino/core/data/sync_engine.dart';
import 'package:postino/core/domain/account.dart';
import 'package:postino/core/domain/mail_action.dart';
import 'package:postino/core/domain/message.dart';
import 'package:postino/core/domain/swipe_actions.dart';
import 'package:postino/core/domain/swipe_actions_repository.dart';
import 'package:postino/design_system/design_system.dart';
import 'package:postino/features/posta/presentation/conversation_view.dart';
import 'package:postino/features/posta/presentation/triage_screen.dart';
import 'package:postino/i18n/strings.g.dart';
import 'package:postino/main.dart';
import 'package:routefly/routefly.dart';

import '../../support/fake_mail_provider.dart';
import '../../support/harness.dart';

late Harness h;
late FakeMailProvider gmail;

/// A Wednesday, 10:00 local: every momento of the picker is after it.
final _now = DateTime(2026, 10, 28, 10);
final _tomorrow = DateTime(2026, 10, 29, 8).toUtc();

/// The inbox: `t` and `u`, both da leggere.
Future<void> _start(
  WidgetTester tester, {
  Size size = const Size(1600, 900),
  String? view,
  ProviderKind provider = ProviderKind.gmail,
}) async {
  tester.view
    ..physicalSize = size
    ..devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  h = await Harness.create();
  h.clock.current = _now;
  gmail = (await h.addAccount('a1', provider: provider))
    ..deliver(msg('m1', conversationId: 't', subject: 'Cena', date: DateTime.utc(2026, 10, 2)))
    ..deliver(msg('m2', conversationId: 'u', subject: 'Pranzo', date: DateTime.utc(2026, 10)));
  await getIt<SyncEngine>().syncAll();
  LocaleSettings.setLocaleSync(AppLocale.it);
  await tester.pumpWidget(TranslationProvider(child: const PostinoApp()));
  unawaited(Routefly.navigate(view == null ? routePaths.posta.path : labelPath('a1', view)));
  await _settle(tester);
}

/// Bounded pumps, never pumpAndSettle once a Snackbar shows: it ticks every second.
Future<void> _settle(WidgetTester tester) async {
  for (var i = 0; i < 8; i++) {
    await tester.pump(const Duration(milliseconds: 100));
    await tester.runAsync(pumpEventQueue);
  }
}

Future<void> _sync(WidgetTester tester) async {
  unawaited(getIt<SyncEngine>().syncAll());
  await _settle(tester);
}

Future<void> _tap(WidgetTester tester, Finder what) async {
  await tester.tap(what);
  await _settle(tester);
}

Future<void> _key(WidgetTester tester, LogicalKeyboardKey key) async {
  await tester.sendKeyEvent(key);
  await _settle(tester);
}

Future<void> _menu(WidgetTester tester, String id, String item) async {
  await tester.tap(_row(id), buttons: kSecondaryButton);
  await _settle(tester);
  await _tap(tester, find.text(item).last);
}

Finder _row(String id) => find.byKey(ValueKey('row-a1-$id'));
Finder get _picker => find.byType(PostinoSnoozePicker);
Finder _choice(String label) => find.descendant(of: _picker, matching: find.text(label));
PostinoMessageTile _tile(WidgetTester tester, String id) => tester.widget<PostinoMessageTile>(_row(id));
String _toast(WidgetTester tester) => tester.widget<PostinoSnackbar>(find.byType(PostinoSnackbar)).message;
Placement _place(String id) => valueOf(gmail.message(id), placementAttribute) as Placement;

/// The Annulla window ends, and the queue goes.
Future<void> _expire(WidgetTester tester) async {
  h.clock.advance(PostinoMotion.undoWindow);
  await tester.pump(PostinoMotion.undoWindow + const Duration(seconds: 1));
  await _settle(tester);
}

void main() {
  testWidgets('from the menu of a row: one tap on Domani, out of the list, in Posticipati with its momento', (
    tester,
  ) async {
    await _start(tester);
    await _menu(tester, 'm1', 'Posticipa');
    expect(_choice('Stasera'), findsOneWidget);
    expect(_choice('18:00'), findsOneWidget);
    await _tap(tester, _choice('Domani'));
    expect(_picker, findsNothing);
    expect(_row('m1'), findsNothing);
    expect(_toast(tester), 'Posticipata a domani alle 08:00');
    expect(gmail.actionCalls, isEmpty, reason: 'Annulla has its time');
    await _expire(tester);
    expect(_place('m1'), Placement.snoozed);

    await _tap(tester, find.byKey(const ValueKey('label-a1-$snoozedLabelId')));
    expect(_tile(tester, 'm1').snoozed, 'Torna domani alle 08:00');
    expect(find.text('Posticipati'), findsWidgets);
  });

  testWidgets('a reply not yet here when it is posticipata: the whole Conversazione stays in arrivo', (tester) async {
    await _start(tester);
    gmail.deliver(msg('reply', conversationId: 't', date: DateTime.utc(2026, 10, 3)), signal: false);
    await _menu(tester, 'm1', 'Posticipa');
    await _tap(tester, _choice('Domani'));
    await _expire(tester);
    expect((_place('m1'), _place('reply')), (Placement.inbox, Placement.inbox));
    expect(_row('reply'), findsOneWidget);
    expect(await getIt<MailStore>().snoozes.of('a1'), isEmpty);
  });

  testWidgets('an older message, downloaded once it is posticipata, goes with it', (tester) async {
    await _start(tester);
    gmail.deliverOutsideWindow(msg('first', conversationId: 't', date: DateTime.utc(2020)));
    await _menu(tester, 'm1', 'Posticipa');
    await _tap(tester, _choice('Domani'));
    await _expire(tester);
    expect(_place('m1'), Placement.snoozed);
    final waits = await getIt<MailStore>().snoozes.waiting('a1');
    expect(waits['t'], hasLength(2));
  });

  testWidgets('closing the picker does nothing, and gives the focus back to the row', (tester) async {
    await _start(tester);
    _tile(tester, 'm1').focusNode!.requestFocus();
    await _settle(tester);
    await _key(tester, LogicalKeyboardKey.keyB);
    expect(_picker, findsOneWidget);
    await _key(tester, LogicalKeyboardKey.escape);
    expect(_picker, findsNothing);
    expect(_row('m1'), findsOneWidget);
    expect(find.byType(PostinoSnackbar), findsNothing);
    expect(_tile(tester, 'm1').focusNode!.hasPrimaryFocus, isTrue);
  });

  testWidgets('with the keyboard alone: b, the arrows and Enter; the focus goes on to the next row', (tester) async {
    await _start(tester, size: const Size(700, 900));
    _tile(tester, 'm1').focusNode!.requestFocus();
    await _settle(tester);
    await _key(tester, LogicalKeyboardKey.keyB);
    await _key(tester, LogicalKeyboardKey.arrowRight);
    await _key(tester, LogicalKeyboardKey.enter);
    expect(_row('m1'), findsNothing);
    expect(_toast(tester), 'Posticipata a domani alle 08:00');
    expect(_tile(tester, 'm2').focusNode!.hasPrimaryFocus, isTrue);
  });

  testWidgets('Annulla puts it back as it was', (tester) async {
    await _start(tester);
    await _menu(tester, 'm1', 'Posticipa');
    await _tap(tester, _choice('Lunedì'));
    expect(_toast(tester), 'Posticipata a lun 2 nov alle 08:00');
    await _tap(tester, find.widgetWithText(PostinoButton, 'Annulla'));
    expect(_row('m1'), findsOneWidget);
    await _expire(tester);
    h.clock.advance(const Duration(days: 9));
    await _sync(tester);
    expect(gmail.actionCalls, isEmpty);
    expect(h.notifications.shown, isEmpty);
  });

  testWidgets('a swipe chosen in the Impostazioni opens the picker and leaves the row until a choice', (tester) async {
    await _start(tester, size: const Size(500, 900));
    unawaited(getIt<SwipeActionsRepository>().set(SwipeDirection.left, SwipeAction.snooze));
    await _settle(tester);
    await tester.drag(_row('m1'), const Offset(-300, 0));
    await _settle(tester);
    expect(_picker, findsOneWidget);
    expect(_row('m1'), findsOneWidget);
    await _tap(tester, _choice('Stasera'));
    expect(_row('m1'), findsNothing);
    expect(_toast(tester), 'Posticipata a oggi alle 18:00');
  });

  testWidgets('from the open Conversazione, its button: the next one opens', (tester) async {
    await _start(tester);
    await _tap(tester, _row('m1'));
    await _tap(
      tester,
      find.descendant(of: find.byType(ConversationView), matching: find.bySemanticsLabel('Posticipa')),
    );
    await _tap(tester, _choice('Domani'));
    expect(_row('m1'), findsNothing);
    expect(tester.widget<ConversationView>(find.byType(ConversationView)).conversationId, 'u');
  });

  testWidgets('a message with no Message-ID, alone in its Conversazione, says why it cannot on IMAP', (tester) async {
    await _start(tester, provider: ProviderKind.imap);
    gmail.deliver(msg('INBOX/1/9', conversationId: 'INBOX/1/9', messageId: '', date: DateTime.utc(2026, 10, 3)));
    await _sync(tester);
    await _menu(tester, 'INBOX/1/9', 'Posticipa');
    expect(_choice('Domani'), findsNothing);
    expect(_toast(tester), contains('identificativo'));
    expect(_row('INBOX/1/9'), findsOneWidget);
  });

  testWidgets('Scegli data… asks the day, then the time', (tester) async {
    await _start(tester);
    await _menu(tester, 'm1', 'Posticipa');
    await _tap(tester, _choice('Scegli data…'));
    await _tap(tester, find.text('30'));
    await _tap(tester, find.text('OK'));
    expect(find.byType(TimePickerDialog), findsOneWidget);
    await _tap(tester, find.text('OK'));
    expect(_row('m1'), findsNothing);
    expect(_toast(tester), 'Posticipata a ven 30 ott alle 11:00');
  });

  testWidgets('after 23:00 today can still be chosen', (tester) async {
    await _start(tester);
    h.clock.current = DateTime(2026, 10, 28, 23, 5);
    await _menu(tester, 'm1', 'Posticipa');
    await _tap(tester, _choice('Scegli data…'));
    final dialog = tester.widget<DatePickerDialog>(find.byType(DatePickerDialog));
    expect((dialog.firstDate, dialog.initialDate), (DateTime(2026, 10, 28), DateTime(2026, 10, 29)));
  });

  testWidgets('a time already past is refused, and the row stays', (tester) async {
    await _start(tester);
    await _menu(tester, 'm1', 'Posticipa');
    await _tap(tester, _choice('Scegli data…'));
    await _tap(tester, find.text('OK'));
    // Today at 11:00, but the picker stayed open past it.
    h.clock.advance(const Duration(hours: 2));
    await _tap(tester, find.text('OK'));
    expect(_row('m1'), findsOneWidget);
    expect(_toast(tester), contains('passato'));
  });

  testWidgets('in Posticipati: Ripristina and Cambia momento, no Archivia', (tester) async {
    await _start(tester);
    unawaited(getIt<SyncEngine>().act('a1', ['m1'], Snooze(_tomorrow)));
    await _settle(tester);
    unawaited(Routefly.navigate(labelPath('a1', snoozedLabelId)));
    await _settle(tester);
    await _menu(tester, 'm1', 'Cambia momento');
    await _tap(tester, _choice('Lunedì'));
    expect(_tile(tester, 'm1').snoozed, 'Torna lun 2 nov alle 08:00');

    await tester.tap(_row('m1'), buttons: kSecondaryButton);
    await _settle(tester);
    expect(find.text('Archivia'), findsNothing);
    await _tap(tester, find.text('Ripristina').last);
    expect(_row('m1'), findsNothing);
    expect(find.text('Nessuna Conversazione posticipata'), findsOneWidget);
    await _expire(tester);
    expect(_place('m1'), Placement.inbox);
  });

  testWidgets('back at its momento: first in the list, da leggere, with its sign read out', (tester) async {
    await _start(tester);
    unawaited(getIt<SyncEngine>().act('a1', ['m2'], Snooze(_tomorrow)));
    await _settle(tester);
    h.clock.advance(const Duration(days: 1));
    await _sync(tester);
    final tile = _tile(tester, 'm2');
    expect((tile.snoozed, tile.unread), ('Posticipata', true));
    expect(tile.semanticLabel, contains('Posticipata'));
    expect(tester.getTopLeft(_row('m2')).dy, lessThan(tester.getTopLeft(_row('m1')).dy));
  });

  testWidgets('one that is not in the posta in arrivo says why it cannot be posticipata', (tester) async {
    await _start(tester);
    gmail.deliver(msg('s', conversationId: 'v', labelIds: const [sentLabelId], isRead: true));
    await _sync(tester);
    unawaited(Routefly.navigate(labelPath('a1', sentLabelId)));
    await _settle(tester);
    await _menu(tester, 's', 'Posticipa');
    expect(_picker, findsNothing);
    expect(_toast(tester), contains('nella posta in arrivo'));
  });

  group('in the Sessione di smistamento', () {
    Future<void> smista(WidgetTester tester) async {
      await _start(tester, size: const Size(420, 900));
      await _tap(tester, find.widgetWithText(PostinoButton, 'Smista'));
      expect(find.byType(TriageScreen), findsOneWidget);
    }

    String? subject() => switch (find.byType(PostinoTriageCard).evaluate()) {
      final cards when cards.isEmpty => null,
      final cards => (cards.last.widget as PostinoTriageCard).subject,
    };

    testWidgets('b opens the picker over the card; closed, the card is still there', (tester) async {
      await smista(tester);
      expect(subject(), 'Pranzo');
      await _key(tester, LogicalKeyboardKey.keyB);
      expect(_picker, findsOneWidget);
      await _key(tester, LogicalKeyboardKey.escape);
      expect((find.byType(TriageScreen).evaluate().length, subject()), (1, 'Pranzo'));
    });

    testWidgets('a momento chosen: the next card, counted in the summary; Annulla brings the card back', (
      tester,
    ) async {
      await smista(tester);
      await _key(tester, LogicalKeyboardKey.keyB);
      await _tap(tester, _choice('Domani'));
      expect(subject(), 'Cena');
      await _key(tester, LogicalKeyboardKey.keyZ);
      expect(subject(), 'Pranzo');

      await _key(tester, LogicalKeyboardKey.keyB);
      await _tap(tester, _choice('Domani'));
      await _expire(tester);
      expect(_place('m2'), Placement.snoozed);
      // Late, the opposite Azione brings it back, da leggere still.
      await _key(tester, LogicalKeyboardKey.keyZ);
      expect(subject(), 'Pranzo');
      expect(_place('m2'), Placement.inbox);
      expect(gmail.message('m2').isRead, isFalse);

      await _key(tester, LogicalKeyboardKey.keyB);
      await _tap(tester, _choice('Domani'));
      await _key(tester, LogicalKeyboardKey.keyJ);
      expect(find.text('Posticipate'), findsOneWidget);
    });
  });
}
