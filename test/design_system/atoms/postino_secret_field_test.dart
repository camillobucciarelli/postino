// A field for a key (#463): obscured, with an eye beside it. Goldens, the text at 200%, keyboard and screen reader.
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:postino/design_system/design_system.dart';

import '../../support/golden_grid.dart';

PostinoSecretField _field([String? error]) => PostinoSecretField(
  label: 'Secret Access Key',
  controller: TextEditingController(text: 'una chiave molto lunga'),
  showLabel: 'Mostra la chiave',
  hideLabel: 'Nascondi la chiave',
  error: error,
);

void main() {
  testComponentGoldens({
    'secret_field': () =>
        Column(spacing: PostinoSpacing.s4, children: [_field(), _field('Incolla la chiave per intero, senza spazi.')]),
  });

  Future<void> pump(WidgetTester tester, {double scale = 1}) async {
    tester.view
      ..physicalSize = const Size(320, 800)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        theme: PostinoTheme.light(),
        home: MediaQuery.withClampedTextScaling(
          minScaleFactor: scale,
          maxScaleFactor: scale,
          child: Scaffold(body: _field()),
        ),
      ),
    );
  }

  bool obscured(WidgetTester tester) => tester.widget<EditableText>(find.byType(EditableText)).obscureText;

  testWidgets('it opens obscured; the eye shows it and hides it, from the keyboard too', (tester) async {
    await pump(tester);
    expect(obscured(tester), isTrue);
    await tester.tap(find.byType(PostinoIconButton));
    await tester.pump();
    expect(obscured(tester), isFalse);
    final shown = tester.widget<EditableText>(find.byType(EditableText));
    expect((shown.autocorrect, shown.enableSuggestions), (false, false));

    await tester.tap(find.byType(EditableText));
    await tester.sendKeyEvent(LogicalKeyboardKey.tab);
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await tester.pump();
    expect(obscured(tester), isTrue);
  });

  testWidgets('the screen reader gets a field with its name, then the command', (tester) async {
    final handle = tester.ensureSemantics();
    await pump(tester);
    expect(
      tester.getSemantics(find.byType(EditableText)),
      isSemantics(label: 'Secret Access Key', isTextField: true, isObscured: true),
    );
    expect(find.semantics.byLabel('Secret Access Key'), findsOne);
    final eye = find.semantics.byPredicate((n) => n.tooltip == 'Mostra la chiave' || n.label == 'Mostra la chiave');
    expect(eye, findsOne);
    expect(eye.evaluate().single, isSemantics(isButton: true, hasTapAction: true, isTextField: false));
    handle.dispose();
  });

  testWidgets('text at 200% fits', (tester) async {
    await pump(tester, scale: 2);
    expect(tester.takeException(), isNull);
  });
}
