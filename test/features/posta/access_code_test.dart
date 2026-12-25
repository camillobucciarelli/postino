// A Codice di accesso (#466) in the app: copied from its row, from the open message, with `y` and from the row menu;
// its message to the Cestino behind Annulla, or left where it is; when it is no longer offered.
import 'dart:async';

import 'package:flutter/gestures.dart' show kSecondaryButton;
import 'package:flutter/semantics.dart' show CustomSemanticsAction;
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:postino/core/data/sync_engine.dart';
import 'package:postino/core/domain/inbox_repository.dart';
import 'package:postino/core/domain/message.dart';
import 'package:postino/core/domain/settings_repository.dart';
import 'package:postino/design_system/design_system.dart';
import 'package:postino/features/posta/presentation/conversation_view.dart';
import 'package:postino/i18n/strings.g.dart';
import 'package:postino/main.dart';
import 'package:routefly/routefly.dart';

import '../../support/fake_mail_provider.dart';
import '../../support/harness.dart';

late Harness h;
late FakeMailProvider gmail;

const _phone = Size(400, 800);
const _desktop = Size(1600, 900);

Message _otp(String id, {String? conversationId, String code = '482913', Duration age = const Duration(minutes: 5)}) =>
    msg(
      id,
      conversationId: conversationId,
      from: 'login@example.org',
      subject: 'Accesso a Example',
      snippet: 'Il tuo codice di verifica è $code',
      date: h.clock.now().subtract(age),
    );

/// The inbox: the Conversazione `t` of [codes] (or one code), and `u` without any.
Future<void> _start(WidgetTester tester, {Size size = _phone, List<Message> Function()? codes, bool? deletes}) async {
  tester.view
    ..physicalSize = size
    ..devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  h = await Harness.create();
  gmail = await h.addAccount('a1');
  for (final m in codes?.call() ?? [_otp('m1', conversationId: 't')]) {
    gmail.deliver(m);
    if (m.snippet.contains('codice')) gmail.bodies[m.id] = MessageBody(m.snippet, BodyKind.testo);
  }
  gmail.deliver(msg('m9', conversationId: 'u', subject: 'Pranzo', date: DateTime.utc(2026, 10)));
  if (deletes != null) await getIt<SettingsRepository>().setDeletesCopiedCode(enabled: deletes);
  await getIt<SyncEngine>().syncAll();
  LocaleSettings.setLocaleSync(AppLocale.it);
  await tester.pumpWidget(TranslationProvider(child: const PostinoApp()));
  unawaited(Routefly.navigate(routePaths.posta.path));
  await _settle(tester);
}

/// Bounded pumps, never pumpAndSettle once a Snackbar shows: it ticks every second.
Future<void> _settle(WidgetTester tester) async {
  for (var i = 0; i < 8; i++) {
    await tester.pump(const Duration(milliseconds: 100));
    await tester.runAsync(pumpEventQueue);
  }
}

Future<void> _tap(WidgetTester tester, Finder what) async {
  await tester.tap(what);
  await _settle(tester);
}

Finder _row(String id) => find.byKey(ValueKey('row-a1-$id'));
Finder get _rowButton => find.byKey(const ValueKey('copy-code'));
Finder _card(String id) => find.byKey(ValueKey('access-code-$id'));

Future<List<String>> _labels(WidgetTester tester, String id) async =>
    (await tester.runAsync(() => getIt<InboxRepository>().watchMessage('a1', id).first))!.labelIds;

void main() {
  testWidgets('the row: copies the code, its message goes to the Cestino, Annulla brings it back', (tester) async {
    await _start(tester);
    expect(find.text('Copia 482 913'), findsOneWidget);
    await _tap(tester, _rowButton);

    expect(h.clipboard.copied, ['482913']);
    expect(find.text('Codice copiato, messaggio eliminato.'), findsOneWidget);
    expect(_row('m1'), findsNothing);
    expect(await _labels(tester, 'm1'), contains(trashLabelId));
    expect(gmail.actionCalls, isEmpty, reason: 'held while Annulla is there');
    expect(find.byType(ConversationView), findsNothing, reason: 'the row did not open');

    await _tap(tester, find.text('Annulla'));
    expect(_row('m1'), findsOneWidget);
    expect(await _labels(tester, 'm1'), isNot(contains(trashLabelId)));
  });

  testWidgets('with the deletion off the message stays, and nothing says it goes', (tester) async {
    await _start(tester, deletes: false);
    await _tap(tester, _rowButton);

    expect(h.clipboard.copied, ['482913']);
    expect(find.text('Codice copiato.'), findsOneWidget);
    expect(await _labels(tester, 'm1'), [inboxLabelId]);

    await _tap(tester, _row('m1'));
    expect(find.descendant(of: _card('m1'), matching: find.text('Copia codice')), findsOneWidget);
  });

  testWidgets('the copy refused: the message stays and a snackbar says so', (tester) async {
    await _start(tester);
    h.clipboard.failure = StateError('refused');
    await _tap(tester, _rowButton);

    expect(find.text('Il sistema non ha copiato il codice. Il messaggio resta qui.'), findsOneWidget);
    expect(await _labels(tester, 'm1'), [inboxLabelId]);
  });

  testWidgets('only the message of the code goes, not its Conversazione', (tester) async {
    await _start(
      tester,
      codes: () => [
        _otp('m1', conversationId: 't', code: '104882', age: const Duration(minutes: 30)),
        _otp('m2', conversationId: 't'),
      ],
    );
    await _tap(tester, _rowButton);

    expect(h.clipboard.copied, ['482913']);
    expect(await _labels(tester, 'm2'), contains(trashLabelId));
    expect(await _labels(tester, 'm1'), [inboxLabelId]);
    expect(find.text('Copia 104 882'), findsOneWidget, reason: 'the row is now the message before');
  });

  testWidgets('an hour after it came the row stops offering it, on screen too; the message still does', (tester) async {
    await _start(tester);
    expect(_rowButton, findsOneWidget);
    h.clock.advance(const Duration(minutes: 56));
    await _settle(tester);
    expect(_rowButton, findsNothing);

    await _tap(tester, _row('m1'));
    expect(_card('m1'), findsOneWidget);
  });

  testWidgets('the open message: the card copies, deletes, and as with Elimina the next Conversazione opens', (
    tester,
  ) async {
    await _start(tester);
    await _tap(tester, _row('m1'));
    expect(find.descendant(of: _card('m1'), matching: find.text('482 913')), findsOneWidget);
    await _tap(tester, find.text('Copia ed elimina'));

    expect(h.clipboard.copied, ['482913']);
    expect(tester.widget<ConversationView>(find.byType(ConversationView)).conversationId, 'u');
    expect(find.text('Codice copiato, messaggio eliminato.'), findsOneWidget);
    expect(await _labels(tester, 'm1'), contains(trashLabelId));
  });

  testWidgets('the open message of a longer Conversazione: it stays open with the others', (tester) async {
    await _start(
      tester,
      codes: () => [
        msg('m0', conversationId: 't', subject: 'Accesso a Example', date: DateTime.utc(2026, 10, 27)),
        _otp('m2', conversationId: 't'),
      ],
    );
    await _tap(tester, _row('m2'));
    await _tap(tester, find.text('Copia ed elimina'));

    expect(find.byType(ConversationView), findsOneWidget);
    expect(_card('m2'), findsNothing);
    expect(await _labels(tester, 'm0'), [inboxLabelId]);
  });

  testWidgets('beside the list: the button of the open row deletes, and the next Conversazione opens', (tester) async {
    await _start(tester, size: _desktop);
    await _tap(tester, _row('m1'));
    await _tap(tester, _rowButton);

    expect(h.clipboard.copied, ['482913']);
    expect(tester.widget<ConversationView>(find.byType(ConversationView)).conversationId, 'u');
  });

  testWidgets('`y` copies the code of the focused row; on a row without one it does nothing', (tester) async {
    await _start(tester);
    Future<void> y(String id) async {
      tester.widget<PostinoMessageTile>(_row(id)).focusNode!.requestFocus();
      await _settle(tester);
      await tester.sendKeyEvent(LogicalKeyboardKey.keyY);
      await _settle(tester);
    }

    await y('m9');
    expect(h.clipboard.copied, isEmpty);
    await y('m1');
    expect(h.clipboard.copied, ['482913']);
    expect(await _labels(tester, 'm1'), contains(trashLabelId));
    expect(
      tester.widget<PostinoMessageTile>(_row('m9')).focusNode!.hasPrimaryFocus,
      isTrue,
      reason: 'the focus moves on',
    );
  });

  testWidgets('`y` with the Conversazione open copies its code, also when the row no longer offers it', (tester) async {
    await _start(
      tester,
      codes: () => [_otp('m1', conversationId: 't', age: const Duration(hours: 5))],
    );
    expect(_rowButton, findsNothing);
    await _tap(tester, _row('m1'));
    await tester.sendKeyEvent(LogicalKeyboardKey.keyY);
    await _settle(tester);
    expect(h.clipboard.copied, ['482913']);
    expect(tester.widget<ConversationView>(find.byType(ConversationView)).conversationId, 'u');
  });

  testWidgets('two taps on the button are one: Annulla still brings the message back', (tester) async {
    await _start(tester);
    await _tap(tester, _row('m1'));
    await tester.tap(find.text('Copia ed elimina'));
    await tester.tap(find.text('Copia ed elimina'));
    await _settle(tester);
    expect(h.clipboard.copied, ['482913']);

    await _tap(tester, find.text('Annulla'));
    expect(await _labels(tester, 'm1'), [inboxLabelId]);
  });

  testWidgets('`y` with two codes in the Conversazione copies the latest', (tester) async {
    await _start(
      tester,
      codes: () => [
        _otp('m1', conversationId: 't', code: '104882', age: const Duration(minutes: 30)),
        _otp('m2', conversationId: 't'),
      ],
    );
    await _tap(tester, _row('m2'));
    await tester.sendKeyEvent(LogicalKeyboardKey.keyY);
    await _settle(tester);
    expect(h.clipboard.copied, ['482913']);
    expect(await _labels(tester, 'm1'), [inboxLabelId]);
  });

  testWidgets('a reply of the user in the Conversazione does not hide the code that came after', (tester) async {
    await _start(
      tester,
      codes: () => [
        msg('m0', conversationId: 't', labelIds: [sentLabelId], date: DateTime.utc(2026, 10, 2)),
        _otp('m1', conversationId: 't'),
      ],
    );
    expect(_rowButton, findsOneWidget);
  });

  testWidgets('the menu of the row and the screen reader have it too', (tester) async {
    await _start(tester);
    final tile = tester.widget<PostinoMessageTile>(_row('m1'));
    expect(tile.semanticLabel, contains('codice di accesso 4 8 2 9 1 3'));
    const action = CustomSemanticsAction(label: 'Copia il codice 4 8 2 9 1 3 ed elimina il messaggio');
    expect(tile.customSemanticsActions!.keys, contains(action));

    await tester.tap(_row('m1'), buttons: kSecondaryButton);
    await _settle(tester);
    await _tap(tester, find.text('Copia il codice di accesso'));
    expect(h.clipboard.copied, ['482913']);
  });
}
