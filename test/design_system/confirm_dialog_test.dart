// Il dialogo di conferma: il focus parte da Annulla, quindi il primo Invio annulla e chiude; il tasto che l'ha aperto,
// tenuto premuto, non risponde al posto dell'utente.
// ignore: deprecated_member_use
import 'package:flutter/material.dart' show MaterialApp, Scaffold;
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:postino/design_system/design_system.dart';

void main() {
  late List<bool> answers;

  /// A page with a focused button that opens the dialog.
  Future<void> start(WidgetTester tester) async {
    answers = [];
    await tester.pumpWidget(
      MaterialApp(
        theme: PostinoTheme.light(),
        home: Scaffold(
          body: Builder(
            builder: (context) => PostinoButton(
              label: 'Apri',
              autofocus: true,
              onPressed: () async => answers.add(
                await showPostinoConfirmDialog(
                  context,
                  title: 'Sicuro?',
                  message: 'Non si torna indietro.',
                  confirmLabel: 'Procedi',
                  cancelLabel: 'Annulla',
                ),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  for (final key in [LogicalKeyboardKey.enter, LogicalKeyboardKey.space]) {
    testWidgets('${key.keyLabel} right after opening cancels and closes', (tester) async {
      await start(tester);
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await tester.pumpAndSettle();
      expect(find.text('Sicuro?'), findsOneWidget);

      await tester.sendKeyEvent(key);
      await tester.pumpAndSettle();
      expect(find.text('Sicuro?'), findsNothing);
      expect(answers, [false]);
    });

    testWidgets('${key.keyLabel} held since before the dialog does not answer it', (tester) async {
      await start(tester);
      await tester.sendKeyDownEvent(key);
      await tester.pumpAndSettle();
      for (var i = 0; i < 3; i++) {
        await tester.sendKeyRepeatEvent(key);
        await tester.pumpAndSettle();
      }
      await tester.sendKeyUpEvent(key);
      await tester.pumpAndSettle();
      expect(find.text('Sicuro?'), findsOneWidget);
      expect(answers, isEmpty);
    });
  }

  testWidgets('one Tab reaches the confirm button, and Invio picks it', (tester) async {
    await start(tester);
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await tester.pumpAndSettle();
    await tester.sendKeyEvent(LogicalKeyboardKey.tab);
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await tester.pumpAndSettle();
    expect(answers, [true]);
  });

  testWidgets('Esc cancels', (tester) async {
    await start(tester);
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await tester.pumpAndSettle();
    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await tester.pumpAndSettle();
    expect(answers, [false]);
  });
}
