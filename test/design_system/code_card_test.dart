// The Codice di accesso (#466): its card above the body and its button in the row. Goldens, the text at 200%, and what
// the screen reader and the pointer get.
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:postino/design_system/design_system.dart';

import '../support/golden_grid.dart';

void _noop() {}

PostinoCodeCard _card({VoidCallback onCopy = _noop}) => PostinoCodeCard(
  title: 'Codice di accesso',
  code: '482 913',
  codeSemanticLabel: '4 8 2 9 1 3',
  actionLabel: 'Copia ed elimina',
  onCopy: onCopy,
);

PostinoMessageTile _tile({VoidCallback onCopy = _noop, VoidCallback onTap = _noop}) => PostinoMessageTile(
  sender: 'Example',
  subject: 'Il tuo codice di verifica',
  preview: 'Usa il codice 482913 per accedere. Scade tra 10 minuti.',
  time: '09:42',
  unread: true,
  starred: false,
  semanticLabel: 'Example, codice',
  code: (label: 'Copia 482 913', onCopy: onCopy),
  onTap: onTap,
);

Future<void> _pump(WidgetTester tester, Widget child, {double width = 400, double scale = 1}) async {
  tester.view
    ..physicalSize = Size(width, 800)
    ..devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    MaterialApp(
      theme: PostinoTheme.light(),
      home: MediaQuery.withClampedTextScaling(
        minScaleFactor: scale,
        maxScaleFactor: scale,
        child: Scaffold(
          body: Align(alignment: Alignment.topLeft, child: child),
        ),
      ),
    ),
  );
}

void main() {
  testComponentGoldens({'code_card': _card, 'message_list_item_code': _tile});

  testWidgets('the card: the button beside the code when it fits, under it when it does not', (tester) async {
    await _pump(tester, _card(), width: 600);
    expect(tester.getTopLeft(find.byType(PostinoButton)).dx, greaterThan(tester.getTopRight(find.text('482 913')).dx));

    await _pump(tester, _card(), width: 280, scale: 2);
    expect(tester.takeException(), isNull);
    expect(tester.getTopLeft(find.byType(PostinoButton)).dy, greaterThan(tester.getTopLeft(find.text('482 913')).dy));
  });

  testWidgets('the card: the code is read one digit at a time, and its button is a button', (tester) async {
    final semantics = tester.ensureSemantics();
    var copied = 0;
    await _pump(tester, _card(onCopy: () => copied++));
    expect(find.bySemanticsLabel(RegExp('4 8 2 9 1 3')), findsOneWidget);
    expect(
      tester.getSemantics(find.widgetWithText(FilledButton, 'Copia ed elimina')),
      isSemantics(label: 'Copia ed elimina', isButton: true, hasTapAction: true),
    );
    await tester.tap(find.text('Copia ed elimina'));
    expect(copied, 1);
    semantics.dispose();
  });

  testWidgets('the row: its button copies and does not open; it takes no focus', (tester) async {
    var copied = 0;
    var opened = 0;
    await _pump(tester, _tile(onCopy: () => copied++, onTap: () => opened++));
    await tester.tap(find.text('Copia 482 913'));
    expect((copied, opened), (1, 0));
    final button = Focus.of(tester.element(find.text('Copia 482 913')));
    expect(button.canRequestFocus, isFalse, reason: 'the row is one Tab stop');
  });

  testWidgets('the row at 200%: whole', (tester) async {
    await _pump(tester, _tile(), width: 320, scale: 2);
    expect(tester.takeException(), isNull);
  });
}
