// The Sessione di smistamento (#442) in the app: from «Smista» to the summary, with the swipes, the keyboard, Annulla
// within and after its window, the Conversazione and the answer opened over it.
import 'dart:async';

import 'package:flutter/gestures.dart' show PointerDeviceKind;
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart' show CustomSemanticsAction;
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:postino/core/domain/account.dart';
import 'package:postino/core/domain/mail_action.dart';
import 'package:postino/core/domain/mail_sync.dart';
import 'package:postino/core/domain/message.dart';
import 'package:postino/core/domain/swipe_actions.dart';
import 'package:postino/core/domain/swipe_actions_repository.dart';
import 'package:postino/design_system/design_system.dart';
import 'package:postino/features/composizione/presentation/composer_view.dart';
import 'package:postino/features/posta/presentation/conversation_view.dart';
import 'package:postino/features/posta/presentation/triage_messages.dart';
import 'package:postino/features/posta/presentation/triage_screen.dart';
import 'package:postino/i18n/strings.g.dart';
import 'package:postino/main.dart';
import 'package:routefly/routefly.dart';

import '../../support/fake_mail_provider.dart';
import '../../support/harness.dart';
import '../../support/system_back.dart';

late Harness _h;
late SystemBack _system;

/// An answer in Inviati, in the Conversazione of the first card.
final _reply = msg(
  's',
  conversationId: 't-1',
  isRead: true,
  labelIds: [sentLabelId],
  date: DateTime.utc(2026, 10, 1, 9),
);

/// Da leggere `1..3` (1 the oldest) and a read one in the Account `a1`, one da leggere (the oldest of all) in `a2`.
Future<FakeMailProvider> _start(
  WidgetTester tester, {
  Size size = const Size(420, 900),
  String? accountId,
  ProviderKind provider = ProviderKind.gmail,
}) async {
  _system = SystemBack.install(tester);
  tester.view
    ..physicalSize = size
    ..devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  _h = await Harness.create();
  final p = await _h.addAccount('a1', provider: provider);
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

/// More mail for the Conversazione of the first card, synced here.
Future<void> _more(
  WidgetTester tester,
  FakeMailProvider p,
  List<Message> messages, {
  List<String> gone = const [],
}) async {
  gone.forEach(p.removeRemotely);
  messages.forEach(p.deliver);
  unawaited(getIt<MailSync>().syncAll());
  await _settle(tester);
}

Future<Map<String, List<String>>> _labels(WidgetTester tester) async => {
  for (final m in (await tester.runAsync(() => messagesOf('a1', 't-1')))!) m.id: m.labelIds,
};

Future<void> _pickViaggi(WidgetTester tester) async {
  await _key(tester, LogicalKeyboardKey.keyL, character: 'l');
  await tester.tap(find.descendant(of: find.byType(PostinoLabelPicker), matching: find.text('Viaggi')));
  await _settle(tester);
  await _key(tester, LogicalKeyboardKey.escape);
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

  testWidgets('in the Conversazione the first Esc clears a selection, the second closes it', (tester) async {
    await _start(tester, accountId: 'a1');
    await _key(tester, LogicalKeyboardKey.enter);
    final body = find.descendant(
      of: find.byType(ConversationView),
      matching: find.textContaining('Corpo di 1', findRichText: true),
    );
    final from = tester.getTopLeft(body.first);
    final drag = await tester.startGesture(from + const Offset(2, 5), kind: PointerDeviceKind.mouse);
    await tester.pump();
    await drag.moveTo(from + const Offset(60, 5));
    await tester.pump();
    await drag.up();
    await _settle(tester);
    await _key(tester, LogicalKeyboardKey.escape);
    expect(find.byType(ConversationView), findsOneWidget);
    await _key(tester, LogicalKeyboardKey.escape);
    expect(find.byType(ConversationView), findsNothing);
  });

  testWidgets('archived from the Conversazione, the next card is in front', (tester) async {
    await _start(tester, accountId: 'a1');
    await _key(tester, LogicalKeyboardKey.enter);
    expect(find.byType(ConversationView), findsOneWidget, reason: 'Enter opens the first card too');
    await _key(tester, LogicalKeyboardKey.keyE, character: 'e');
    expect(find.byType(ConversationView), findsNothing);
    expect(_subject, 'Oggetto 2');
  });

  for (final late in [false, true]) {
    testWidgets('Elimina in the Conversazione counts, and Annulla brings the card back (late: $late)', (tester) async {
      await _start(tester, accountId: 'a1');
      await _key(tester, LogicalKeyboardKey.enter);
      await _key(tester, LogicalKeyboardKey.digit3, character: '#');
      expect(find.byType(PostinoSnackbar), findsNothing, reason: 'one Annulla, that of the Sessione');
      await _tap(tester, 'skip');
      await _tap(tester, 'skip');
      expect(find.text('Eliminate'), findsOneWidget);
      if (late) await _windowOver(tester);
      for (final _ in [1, 2, 3]) {
        await _tap(tester, 'undo');
      }
      expect(_subject, 'Oggetto 1');
      expect((await _labels(tester))['1'], contains(inboxLabelId));
    });
  }

  testWidgets('a key held down is one Azione, j too', (tester) async {
    await _start(tester, accountId: 'a1');
    for (final (key, character, next) in const [
      (LogicalKeyboardKey.keyJ, 'j', 'Oggetto 2'),
      (LogicalKeyboardKey.arrowLeft, null, 'Oggetto 3'),
    ]) {
      await tester.sendKeyDownEvent(key, character: character);
      for (var i = 0; i < 4; i++) {
        await tester.sendKeyRepeatEvent(key, character: character);
      }
      await tester.sendKeyUpEvent(key);
      await _settle(tester);
      expect(_subject, next);
    }
  });

  testWidgets('two fingers on a trackpad run no Azione', (tester) async {
    await _start(tester, accountId: 'a1');
    final pan = await tester.createGesture(kind: PointerDeviceKind.trackpad);
    final at = tester.getCenter(find.byType(PostinoTriageCard));
    await pan.panZoomStart(at);
    for (var i = 1; i <= 15; i++) {
      await pan.panZoomUpdate(at, pan: Offset(0, 20.0 * i));
      await tester.pump(const Duration(milliseconds: 16));
    }
    await pan.panZoomEnd();
    await _settle(tester);
    expect(_subject, 'Oggetto 1');
  });

  testWidgets('Annulla after the window takes the Stella off, and puts one taken off back', (tester) async {
    final p = await _start(tester, accountId: 'a1');
    await _more(tester, p, [msg('2', subject: 'Oggetto 2', date: DateTime.utc(2026, 10, 1, 9, 2), isStarred: true)]);
    await _tap(tester, 'up');
    await _tap(tester, 'up');
    await _windowOver(tester);
    expect({for (final c in p.actionCalls) c.$1: c.$2}, {'1': const Star(), '2': const Unstar()});
    await _tap(tester, 'undo');
    await _tap(tester, 'undo');
    expect({for (final c in p.actionCalls.skip(2)) c.$1: c.$2}, {'1': const Unstar(), '2': const Star()});
  });

  testWidgets('Annulla of Elimina: a reply in Inviati does not come to the posta in arrivo', (tester) async {
    final p = await _start(tester, accountId: 'a1');
    await _more(tester, p, [_reply]);
    await _tap(tester, 'down');
    await _windowOver(tester);
    await _tap(tester, 'undo');
    expect(await _labels(tester), {
      '1': [inboxLabelId],
      's': [sentLabelId],
    });
  });

  testWidgets('with folders, a late Annulla puts a reply back in Inviati', (tester) async {
    final p = await _start(tester, accountId: 'a1', provider: ProviderKind.imap);
    await _more(tester, p, [_reply]);
    await _tap(tester, 'down');
    await _windowOver(tester);
    // The server moved it: another id, and the folder it was in is nowhere to be read.
    await _more(
      tester,
      p,
      [
        msg('t', conversationId: 't-1', messageId: _reply.messageId, isRead: true, labelIds: [trashLabelId]),
      ],
      gone: ['s'],
    );
    await _tap(tester, 'undo');
    await _settle(tester);
    expect(
      [
        for (final c in p.actionCalls)
          if (c.$1 == 't') c.$2,
      ],
      [const Archive(), const ApplyLabel(sentLabelId)],
    );
    expect((await _labels(tester))['t'], [sentLabelId]);
  });

  testWidgets('Annulla of Archivia finds the archived copy, not the one in Inviati of the same mail', (tester) async {
    final p = await _start(tester, accountId: 'a1', provider: ProviderKind.imap);
    final date = DateTime.utc(2026, 10, 1, 9, 1);
    Message copy(String id, List<String> labels) =>
        msg(id, conversationId: 't-1', messageId: '<1@example.com>', isRead: true, labelIds: labels, date: date);
    await _more(tester, p, [
      copy('A', [sentLabelId]),
    ]);
    await _tap(tester, 'left');
    await _windowOver(tester);
    await _more(tester, p, [copy('B', const [])], gone: ['1']);
    await _tap(tester, 'undo');
    expect(await _labels(tester), {
      'A': [sentLabelId],
      'B': [inboxLabelId],
    });
  });

  testWidgets('with folders, a late Annulla of Elimina brings back both copies of a mail to oneself', (tester) async {
    final p = await _start(tester, accountId: 'a1', provider: ProviderKind.imap);
    final date = DateTime.utc(2026, 10, 1, 9, 1);
    Message copy(String id, List<String> labels) =>
        msg(id, conversationId: 't-1', messageId: '<1@example.com>', isRead: true, labelIds: labels, date: date);
    await _more(tester, p, [
      copy('A', [sentLabelId]),
    ]);
    await _tap(tester, 'down');
    await _windowOver(tester);
    // The server moved both: new ids, the same Message-ID.
    await _more(
      tester,
      p,
      [
        copy('T1', [trashLabelId]),
        copy('T2', [trashLabelId]),
      ],
      gone: ['1', 'A'],
    );
    await _tap(tester, 'undo');
    await _settle(tester);
    expect(
      (await _labels(tester)).values,
      unorderedEquals([
        [inboxLabelId],
        [sentLabelId],
      ]),
    );
  });

  testWidgets('a late Annulla of Elimina fetches what the sync took away; offline it says so, and can be retried', (
    tester,
  ) async {
    // As when a sync started over drops a message older than the window.
    final p = await _start(tester, accountId: 'a1', provider: ProviderKind.microsoft);
    await _tap(tester, 'down');
    await _windowOver(tester);
    p.deliverOutsideWindow(msg('1', subject: 'Oggetto 1', labelIds: [trashLabelId]));
    await _more(tester, p, [], gone: ['1']);
    expect(await _labels(tester), isEmpty);
    p.goOffline();
    await _tap(tester, 'undo');
    expect(_subject, 'Oggetto 2');
    expect(find.textContaining('Annullamento non riuscito'), findsOneWidget);
    p.goOnline();
    await tester.tap(find.text('Riprova'));
    await _settle(tester);
    expect(_subject, 'Oggetto 1');
    expect(await _labels(tester), {
      '1': [inboxLabelId],
    });
    expect(p.actionCalls.last.$2.wanted, Placement.inbox);
  });

  testWidgets('leaving the Sessione takes away the «Riprova» of an Annulla that failed', (tester) async {
    final p = await _start(tester, accountId: 'a1', provider: ProviderKind.microsoft);
    await _tap(tester, 'down');
    await _windowOver(tester);
    await _more(tester, p, [], gone: ['1']);
    p.goOffline();
    await _tap(tester, 'undo');
    expect(find.text('Riprova'), findsOneWidget);
    await _key(tester, LogicalKeyboardKey.escape);
    await _settle(tester);
    expect(find.byType(TriageScreen), findsNothing);
    expect(find.textContaining('Annullamento non riuscito'), findsNothing);
  });

  test('two copies of a mail that moved are told apart by their place', () {
    Message copy(String id, List<String> labels) => msg(id, messageId: '<1@example.com>', labelIds: labels);
    final before = [
      copy('1', [inboxLabelId]),
      copy('A', [sentLabelId]),
    ];
    Map<String, String> found(List<Message> now) => messagesNow(before, now).map((id, m) => MapEntry(id, m.id));
    expect(
      found([
        copy('x', []),
        copy('y', [inboxLabelId]),
      ]),
      {'1': 'y', 'A': 'x'},
    );
    expect(
      found([
        copy('x', [sentLabelId]),
        copy('y', []),
      ]),
      {'1': 'y', 'A': 'x'},
    );
    expect(
      found([
        copy('x', [trashLabelId]),
        copy('y', [trashLabelId]),
      ]).values,
      unorderedEquals(['x', 'y']),
    );
    expect(
      found([
        copy('x', [trashLabelId]),
      ]),
      hasLength(1),
    );
  });

  testWidgets('an Azione right after Annulla does not cross with it', (tester) async {
    await _start(tester, accountId: 'a1');
    await _tap(tester, 'left');
    await _windowOver(tester);
    await tester.sendKeyEvent(LogicalKeyboardKey.keyZ, character: 'z');
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowLeft);
    await _settle(tester);
    expect(_subject, 'Oggetto 1');
    expect((await _labels(tester))['1'], [inboxLabelId]);
    await _tap(tester, 'left');
    expect(_subject, 'Oggetto 2');
    expect((await _labels(tester))['1'], isEmpty);
  });

  testWidgets('the summary says how long it took', (tester) async {
    await _start(tester, accountId: 'a1');
    await _tap(tester, 'right');
    await _tap(tester, 'right');
    _h.clock.advance(const Duration(minutes: 5));
    await _tap(tester, 'right');
    expect(find.text('3 conversazioni smistate in 5 minuti.'), findsOneWidget);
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
    await _tap(tester, 'undo');
    expect(_subject, 'Oggetto 1');
    expect(p.actionCalls.map((c) => (c.$1, c.$2)), contains(('1', const MarkUnread())));
  });

  testWidgets('Etichette: closed with no change the card stays', (tester) async {
    await _start(tester, accountId: 'a1');
    await _key(tester, LogicalKeyboardKey.keyL, character: 'l');
    expect(find.byType(PostinoLabelPicker), findsOneWidget);
    await _key(tester, LogicalKeyboardKey.escape);
    expect(_subject, 'Oggetto 1');
  });

  testWidgets('Etichette: messages in the Cestino, or fetched by the picker, are no change', (tester) async {
    final p = await _start(tester, accountId: 'a1');
    await _more(tester, p, [
      msg('cestino', conversationId: 't-1', isRead: true, labelIds: [trashLabelId, 'Label_12']),
    ]);
    p.deliverOutsideWindow(msg('vecchio', conversationId: 't-1', isRead: true, labelIds: ['Label_12']));
    await _key(tester, LogicalKeyboardKey.keyL, character: 'l');
    await _key(tester, LogicalKeyboardKey.escape);
    expect(await _labels(tester), contains('vecchio'));
    expect(_subject, 'Oggetto 1');
  });

  testWidgets('Etichette: Annulla while the picker still fetches, the Etichetta does not come back', (tester) async {
    final p = await _start(tester, accountId: 'a1');
    p.deliverOutsideWindow(msg('vecchio', conversationId: 't-1', isRead: true));
    final fetching = p.holdConversation = Completer<void>();
    await _pickViaggi(tester);
    expect(_subject, 'Oggetto 2');
    await _tap(tester, 'undo');
    fetching.complete();
    await _settle(tester);
    await _windowOver(tester);
    final labels = await _labels(tester);
    expect(labels, hasLength(2));
    expect(labels.values.expand((l) => l), isNot(contains('Label_12')));
  });

  testWidgets('Etichette: Annulla reaches the older messages the picker fetched', (tester) async {
    final p = await _start(tester, accountId: 'a1');
    p.deliverOutsideWindow(msg('vecchio', conversationId: 't-1', isRead: true));
    await _pickViaggi(tester);
    await _windowOver(tester);
    expect((await _labels(tester))['vecchio'], contains('Label_12'));
    await _tap(tester, 'undo');
    await _windowOver(tester);
    expect((await _labels(tester)).values.expand((l) => l), isNot(contains('Label_12')));
  });

  testWidgets('Etichette: Annulla leaves the Etichetta on the messages that had it before', (tester) async {
    final p = await _start(tester, accountId: 'a1');
    await _more(tester, p, [
      msg('cestino', conversationId: 't-1', isRead: true, labelIds: [trashLabelId, 'Label_12']),
    ]);
    p.deliverOutsideWindow(msg('vecchio', conversationId: 't-1', isRead: true, labelIds: ['Label_12']));
    final fetching = p.holdConversation = Completer<void>();
    await _pickViaggi(tester);
    fetching.complete();
    await _windowOver(tester);
    expect((await _labels(tester))['1'], contains('Label_12'));
    await _tap(tester, 'undo');
    await _windowOver(tester);
    final labels = await _labels(tester);
    expect(labels['1'], [inboxLabelId]);
    expect(labels['cestino'], unorderedEquals([trashLabelId, 'Label_12']));
    expect(labels['vecchio'], ['Label_12']);
  });

  testWidgets('Etichette: taken off an older message only, it counts, and Annulla puts it back', (tester) async {
    final p = await _start(tester, accountId: 'a1');
    p.deliverOutsideWindow(msg('vecchio', conversationId: 't-1', isRead: true, labelIds: ['Label_12']));
    await _pickViaggi(tester);
    expect((await _labels(tester))['vecchio'], isEmpty);
    expect(_subject, 'Oggetto 2');
    await _tap(tester, 'undo');
    expect(_subject, 'Oggetto 1');
    expect((await _labels(tester))['vecchio'], ['Label_12']);
  });

  testWidgets('Etichette: a change goes on, and Annulla takes the Etichetta off again', (tester) async {
    final p = await _start(tester, accountId: 'a1');
    Set<String> changed() => {for (final c in p.actionCalls) '${c.$1} ${c.$2}'};
    await _pickViaggi(tester);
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
    // Not on a swipe by default, still there by name.
    tester.semantics.customAction(
      find.semantics.byLabel(RegExp('^2 di 3: Ada 2')),
      const CustomSemanticsAction(label: 'Applica Etichetta'),
    );
    await _settle(tester);
    expect(find.byType(PostinoLabelPicker), findsOneWidget);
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
