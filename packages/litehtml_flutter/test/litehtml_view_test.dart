// HTML su più righe: i tag separano, non servono spazi.
// ignore_for_file: missing_whitespace_between_adjacent_strings
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:litehtml_flutter/litehtml_flutter.dart';

Widget view(String html, double width) => Directionality(
  textDirection: TextDirection.ltr,
  child: Align(
    alignment: Alignment.topLeft,
    child: LitehtmlView(
      html: html,
      width: width,
      errorBuilder: (context, error) => Text('ripiego ${error.failure.name}'),
    ),
  ),
);

void main() {
  final long = '<p>${'parola ' * 100}</p>';

  testWidgets('prende l\'altezza del contenuto e la aggiorna con la larghezza', (tester) async {
    await tester.pumpWidget(view(long, 400));
    final wide = tester.getSize(find.byType(LitehtmlView));
    expect(wide.width, 400);
    expect(wide.height, greaterThan(40));

    await tester.pumpWidget(view(long, 200));
    expect(tester.getSize(find.byType(LitehtmlView)).height, greaterThan(wide.height));
  });

  testWidgets('un nuovo html alla stessa larghezza rifà il documento', (tester) async {
    await tester.pumpWidget(view('<body style="margin: 0"><div style="height: 30px"></div>', 400));
    expect(tester.getSize(find.byType(LitehtmlView)).height, 30);

    await tester.pumpWidget(view('<body style="margin: 0"><div style="height: 70px"></div>', 400));
    expect(tester.getSize(find.byType(LitehtmlView)).height, 70);
  });

  testWidgets('HTML rifiutato → errorBuilder, poi un html valido torna a rendere', (tester) async {
    await tester.pumpWidget(view('${'<div>' * 200}x', 400));
    expect(find.text('ripiego tooDeep'), findsOneWidget);

    // Larghezza nuova con lo stesso HTML rifiutato: nessun nuovo tentativo, resta il ripiego.
    await tester.pumpWidget(view('${'<div>' * 200}x', 300));
    expect(find.text('ripiego tooDeep'), findsOneWidget);

    await tester.pumpWidget(view('<body style="margin: 0"><div style="height: 30px"></div>', 400));
    expect(find.text('ripiego tooDeep'), findsNothing);
    expect(tester.getSize(find.byType(LitehtmlView)).height, 30);
  });

  testWidgets('layout oltre il budget → errorBuilder', (tester) async {
    await tester.pumpWidget(view('${'<table width="600"><tr><td>' * 24}x', 400));
    expect(find.text('ripiego layout'), findsOneWidget);
  });

  for (final css in ['width:1e39px', 'position:absolute;left:9999px']) {
    testWidgets('contenuto di larghezza assurda ($css) → errorBuilder', (tester) async {
      await tester.pumpWidget(view('<div style="$css">x</div>', 360));
      expect(find.text('ripiego layout'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('un\'email larga si rimpicciolisce: media query della colonna, tocco sul link giusto', (tester) async {
    final taps = <String>[];
    const cell = 'width="300" height="100" style="padding:0"';
    await tester.pumpWidget(
      Directionality(
        textDirection: TextDirection.ltr,
        child: Align(
          alignment: Alignment.topLeft,
          child: LitehtmlView(
            html:
                '<style>body{margin:0}@media (max-width:480px){h1{display:none}}</style><h1>titolo</h1>'
                '<table width="600" cellspacing="0"><tr>'
                '<td $cell><a href="a" style="display:block;height:100px">a</a></td>'
                '<td $cell><a href="b" style="display:block;height:100px">b</a></td></tr></table>',
            width: 300,
            onLinkTap: taps.add,
            errorBuilder: (context, error) => Text('ripiego ${error.failure.name}'),
          ),
        ),
      ),
    );
    expect(tester.getSize(find.byType(LitehtmlView)), const Size(300, 50));
    await tester.tapAt(const Offset(100, 25));
    await tester.tapAt(const Offset(200, 25));
    expect(taps, ['a', 'b']);
  });
}
