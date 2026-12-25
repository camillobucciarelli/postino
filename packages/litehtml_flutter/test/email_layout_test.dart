// HTML su più righe: i tag separano, non servono spazi.
// ignore_for_file: missing_whitespace_between_adjacent_strings
import 'dart:ui' as ui;

import 'package:flutter_test/flutter_test.dart';
import 'package:litehtml_flutter/litehtml_flutter.dart';

// HTML sintetici con le strutture che le email usano davvero (tabelle annidate, align, width misti): ogni caso è un
// difetto visto confrontando il motore con Chrome. Il font dei test è Ahem: un carattere è un quadrato di lato
// font-size.

typedef _Laid = ({double height, double contentWidth, Map<String, ui.Rect> words, List<String> sources});

_Laid _lay(
  String body,
  double width, {
  double textScale = 1,
  double? mediaWidth,
  double? imageWidth,
  bool quirks = false,
}) {
  final doc = LitehtmlDocument(
    '${quirks ? '' : '<!DOCTYPE html>'}<body style="margin:0">$body</body>',
    width,
    textScale: textScale,
  );
  addTearDown(doc.dispose);
  final height = doc.layout(width, mediaWidth: mediaWidth, imageWidth: imageWidth);
  return (
    height: height,
    contentWidth: doc.contentWidth,
    words: {for (final f in doc.content().fragments) f.text.trim(): f.rect},
    sources: doc.imageSources,
  );
}

/// Colore ARGB dei [points] del documento.
Future<List<int>> _colors(String body, List<(int, int)> points, {Map<String, ui.Image> images = const {}}) async {
  final doc = LitehtmlDocument('<!DOCTYPE html><body style="margin:0">$body</body>', 100);
  addTearDown(doc.dispose);
  doc.layout(100);
  images.forEach(doc.setImage);
  doc.layout(100);
  final picture = doc.record();
  final image = await picture.toImage(100, 100);
  picture.dispose();
  final bytes = (await image.toByteData())!;
  image.dispose();
  return [
    for (final (x, y) in points)
      () {
        final i = (y * 100 + x) * 4;
        return bytes.getUint8(i + 3) << 24 |
            bytes.getUint8(i) << 16 |
            bytes.getUint8(i + 1) << 8 |
            bytes.getUint8(i + 2);
      }(),
  ];
}

const _bare = 'cellpadding="0" cellspacing="0" border="0"';
const _red = 0xFFFF0000;
const _blue = 0xFF0000FF;

void main() {
  group('allineamento', () {
    test('align=center su una cella centra la tabella più stretta al suo interno', () {
      final w = _lay(
        '<table width="100%" $_bare><tr><td align="center"><table width="100" $_bare><tr><td>x</td></tr></table>'
        '</td></tr></table>',
        300,
      ).words;
      expect(w['x']!.left, 100);
    });

    test('text-align:center in CSS centra il testo, non la tabella', () {
      final w = _lay('<div style="text-align:center"><table width="100" $_bare><tr><td>x</td></tr></table></div>', 300);
      expect(w.words['x']!.left, lessThan(100));
    });
  });

  test('align vale anche per titoli e gruppi di righe; un <th> è centrato se nessuno dice altro', () {
    expect(_lay('<h1 align="center" style="font-size:16px">x</h1>', 116).words['x']!.left, 50);
    String table(String group, String cell, [String style = '']) =>
        '<table width="116" $_bare style="$style"><$group><tr><$cell>x</$cell></tr></tbody></table>';
    double left(String html) => _lay(html, 116).words['x']!.left;
    expect(left(table('tbody align="center"', 'td')), 50);
    expect(left(table('tbody', 'th')), 50);
    expect(left(table('tbody align="left"', 'th')), 0);
    expect(left(table('tbody', 'th', 'text-align:left')), 0);
  });

  group('colonne', () {
    test('quelle in px cedono fino al loro contenuto', () {
      final laid = _lay(
        '<table width="100%" $_bare><tr><td width="300">a</td><td width="300">b</td></tr></table>',
        200,
      );
      expect(laid.contentWidth, 200);
      expect(laid.words['b']!.left, 100);
    });

    test('il max-width di un blocco limita quanto il contenuto allarga la tabella', () {
      final laid = _lay(
        '<table width="100%" $_bare><tr><td>a<div style="max-width:200px">'
        '<div style="display:inline-block;width:300px">b</div></div></td></tr>'
        '<tr><td align="right">c</td></tr></table>',
        200,
      );
      expect(laid.words['c']!.right, 200);
    });

    test('il padding di una tabella sta nella sua larghezza', () {
      final laid = _lay('<table width="100%" $_bare style="padding:0 20px"><tr><td>x</td></tr></table>', 200);
      expect(laid.contentWidth, 200);
      expect(laid.words['x']!.left, 20);
    });
  });

  group('altezza', () {
    test('height in % senza un contenitore di altezza nota vale auto', () {
      final laid = _lay('<table $_bare style="height:100%"><tr><td>x</td></tr></table>', 200);
      expect(laid.height, lessThan(40));
    });

    test('height in % dentro una cella usa quella della cella', () {
      final laid = _lay(
        '<table $_bare><tr><td style="height:120px"><table $_bare style="height:100%"><tr><td>x</td></tr></table>'
        '</td></tr></table>',
        200,
      );
      expect(laid.height, 120);
    });
  });

  group('larghezza del contenuto', () {
    test('una parola che sporge da una tabella annidata conta', () {
      const word = 'aaaaaaaaaaaaaaaaaaaa'; // 20 x 16 px
      final laid = _lay(
        '<table width="100" $_bare><tr><td style="padding:0 10px"><table width="100%" $_bare><tr><td>$word</td></tr>'
        '</table></td></tr></table>',
        100,
      );
      expect(laid.contentWidth, greaterThanOrEqualTo(330));
    });

    test('immagini larghe con un margine a fianco: niente sborda dalla larghezza misurata', () {
      const img = '<img src="a" width="600" height="60">';
      const gutters =
          '<table width="100%" $_bare><tr><td width="20"><img src="b" width="20" height="1"></td><td>$img</td>'
          '<td width="20"><img src="b" width="20" height="1"></td></tr></table>';
      final needed = _lay(gutters, 360).contentWidth;
      expect(needed, greaterThan(360));
      expect(_lay(gutters, needed, mediaWidth: 360, imageWidth: 360).contentWidth, needed);
    });

    test('una tabella position:fixed non allarga né allunga il documento', () {
      const fixed =
          '<table style="position:fixed;left:1000px;top:900px" width="100" height="100"><tr><td>x</td></tr></table>';
      final laid = _lay('<p>testo</p>$fixed', 360);
      expect(laid.contentWidth, 360);
      expect(laid.height, lessThan(100));
    });

    test('un indirizzo lungo va a capo invece di allargare', () {
      expect(_lay('https://example.com/${'abc123' * 20}', 200).contentWidth, 200);
    });

    test('le media query seguono mediaWidth, non la larghezza del layout', () {
      const html = '<style>@media (max-width:480px){p{width:50px}}</style><p style="margin:0">a b c d e</p>';
      expect(_lay(html, 600, mediaWidth: 360).height, greaterThan(_lay(html, 600).height));
    });
  });

  for (final width in ['', 'width="100%"']) {
    test('le tabelle annidate non costano in modo esponenziale ($width)', () {
      var html = 'x';
      for (var i = 0; i < 24; i++) {
        html = '<div style="max-width:600px"><table align="center" $_bare $width><tr><td>$html</td></tr></table></div>';
      }
      expect(_lay(html, 600).words['x'], isNotNull);
    });
  }

  group('testo', () {
    test('senza doctype una tabella non eredita la dimensione del testo, con il doctype sì', () {
      const html = '<div style="font-size:30px"><table $_bare><tr><td>x</td></tr></table></div>';
      expect(_lay(html, 200, quirks: true).words['x']!.width, 16);
      expect(_lay(html, 200).words['x']!.width, 30);
    });

    test('i doctype di HTML 3.2 e 4 senza indirizzo valgono come nessun doctype', () {
      double size(String doctype) {
        final doc = LitehtmlDocument(
          '$doctype<div style="font-size:30px"><table $_bare><tr><td>x</td></tr></table></div>',
          200,
        );
        addTearDown(doc.dispose);
        doc.layout(200);
        return doc.content().fragments.first.rect.width;
      }

      expect(size('<!DOCTYPE HTML PUBLIC "-//W3C//DTD HTML 3.2//EN">'), 16);
      expect(size('<!DOCTYPE HTML PUBLIC "-//W3C//DTD HTML 4.01 Transitional//EN">'), 16);
      const loose = 'http://www.w3.org/TR/html4/loose.dtd';
      expect(size('<!DOCTYPE HTML PUBLIC "-//W3C//DTD HTML 4.01 Transitional//EN" "$loose">'), 30);
    });

    test('text-transform vale anche per le lettere accentate', () {
      expect(_lay('<p style="text-transform:uppercase">più ÿ š</p>', 300).words.keys.join(' '), 'PIÙ Ÿ Š');
      expect(_lay('<p style="text-transform:lowercase">PIÙ ΑΣ Ж</p>', 300).words.keys.join(' '), 'più ασ ж');
      expect(_lay('<p style="text-transform:capitalize">èra ora</p>', 300).words.keys.join(' '), 'Èra Ora');
    });

    test('letter-spacing allarga il testo', () {
      final plain = _lay('<span>abcd</span>', 300).words['abcd']!.width;
      expect(_lay('<span style="letter-spacing:2px">abcd</span>', 300).words['abcd']!.width, plain + 8);
    });

    test('textScale ingrandisce testo e altezze fisse che lo contengono, non le larghezze', () {
      const html = '<div style="width:100px;height:20px;line-height:20px">ab</div><div>c</div>';
      final one = _lay(html, 200).words;
      final two = _lay(html, 200, textScale: 2).words;
      expect(two['ab']!.width, one['ab']!.width * 2);
      expect(two['c']!.top, greaterThanOrEqualTo(40));
    });

    test('ingrandita, una parola che sta sulla riga dopo ci va intera', () {
      // 32 px a carattere, 13 per riga: «punti guadag» ci starebbe, ma «guadagnato» si spezzerebbe.
      final words = _lay('punti guadagnato', 420, textScale: 2).words;
      expect(words['guadagnato']!.top, greaterThan(words['punti']!.top));
    });

    test('ingrandita, una parola resta intera se la tabella ha posto per lei', () {
      const html =
          '<table width="600" $_bare><tr><td>Informazioni</td><td>una frase con molte parole che va a capo</td>'
          '</tr></table>';
      final laid = _lay(html, 600, textScale: 2);
      expect(laid.contentWidth, 600);
      expect(laid.words.keys, contains('Informazioni'));
    });

    test('capitalize non tocca i pezzi interni di una parola divisa', () {
      const html = '<p style="text-transform:capitalize">comunicazione</p>';
      final doc = LitehtmlDocument('<!DOCTYPE html>$html', 220, textScale: 2);
      addTearDown(doc.dispose);
      doc.layout(220);
      expect(doc.content().plainText, 'Comunicazione');
    });

    test('un’interlinea in ch o ex si ingrandisce una volta sola', () {
      for (final unit in ['ch', 'ex']) {
        double height(double scale) => _lay('<div style="line-height:4$unit">x</div>', 300, textScale: scale).height;
        expect(height(2), closeTo(height(1) * 2, 1), reason: unit);
      }
    });

    test('ingrandito, una parola più larga della colonna va a capo e si copia intera', () {
      final doc = LitehtmlDocument('<!DOCTYPE html><body style="margin:0">comunicazione</body>', 220, textScale: 2);
      addTearDown(doc.dispose);
      doc.layout(220);
      expect(doc.contentWidth, 220);
      expect(doc.content().plainText, 'comunicazione');
    });
  });

  group('disegno', () {
    test('bgcolor del body copre il documento', () async {
      final doc = LitehtmlDocument('<!DOCTYPE html><body bgcolor="#ff0000" style="margin:0;height:50px">', 50);
      addTearDown(doc.dispose);
      doc.layout(50);
      final image = await doc.record().toImage(50, 50);
      final bytes = (await image.toByteData())!;
      expect([bytes.getUint8(0), bytes.getUint8(1)], [255, 0]);
    });

    test('un gradiente lineare va dal primo colore all’ultimo', () async {
      final c = await _colors('<div style="height:100px;background:linear-gradient(to right,#f00,#00f)"></div>', [
        (1, 50),
        (98, 50),
      ]);
      expect((c[0] >> 16) & 0xFF, greaterThan(240));
      expect(c[1] & 0xFF, greaterThan(240));
    });

    test('uno sfondo si chiede come le immagini e si ripete', () async {
      final recorder = ui.PictureRecorder();
      ui.Canvas(recorder)
        ..drawRect(const ui.Rect.fromLTWH(0, 0, 5, 10), ui.Paint()..color = const ui.Color(_red))
        ..drawRect(const ui.Rect.fromLTWH(5, 0, 5, 10), ui.Paint()..color = const ui.Color(_blue));
      final tile = await recorder.endRecording().toImage(10, 10);
      const html = '<div style="height:100px;background:url(bg.png)"></div>';
      expect(_lay(html, 100).sources, ['bg.png']);
      expect(await _colors(html, [(2, 5), (7, 5), (92, 95), (97, 95)], images: {'bg.png': tile}), [
        _red,
        _blue,
        _red,
        _blue,
      ]);
    });

    test('un gradiente radiale parte dal centro', () async {
      final c = await _colors('<div style="height:100px;background:radial-gradient(circle,#f00,#00f)"></div>', [
        (50, 50),
        (1, 1),
        (1, 50),
      ]);
      expect((c[0] >> 16) & 0xFF, greaterThan(240));
      expect(c[1] & 0xFF, greaterThan(240));
      expect(c[2] & 0xFF, inInclusiveRange(150, 200));
    });

    test('lati diversi con angoli arrotondati seguono la curva', () async {
      const html =
          '<div style="height:60px;border:2px solid #00f;border-top:10px solid #f00;border-radius:30px"></div>';
      final c = await _colors(html, [(1, 1), (50, 5), (12, 12), (1, 40), (50, 40)]);
      expect(c, [0, _red, _red, _blue, 0]);
    });

    test('una tabella con overflow:hidden e angoli arrotondati ritaglia le celle', () async {
      const html =
          '<table width="100" $_bare style="border-radius:30px;overflow:hidden"><tr><td height="100" bgcolor="#ff0000">'
          '</td></tr></table>';
      expect(await _colors(html, [(2, 2), (50, 50)]), [0, _red]);
    });

    test('uno sfondo di 1 px in molti blocchi è un comando per blocco', () async {
      final recorder = ui.PictureRecorder();
      ui.Canvas(recorder).drawColor(const ui.Color(_red), ui.BlendMode.src);
      final dot = await recorder.endRecording().toImage(1, 1);
      final doc = LitehtmlDocument('<style>div{background:url(a);height:64px}</style>${'<div></div>' * 500}', 360);
      addTearDown(doc.dispose);
      doc
        ..layout(360)
        ..setImage('a', dot);
      final picture = doc.record();
      expect(picture.approximateBytesUsed, lessThan(2 * 1024 * 1024));
      picture.dispose();
    });

    test('oltre il tetto dei tratti un bordo si disegna pieno', () async {
      // 19995 punti su 20000: ai 6 tratti del bordo dopo non ne restano abbastanza.
      const spent = '<div style="position:absolute;left:0;top:200px;width:1px;height:39990px;border-left:1px dotted">';
      final row = await _colors('$spent</div><div style="position:relative;border-top:4px dashed #f00"></div>', [
        for (var x = 10; x < 60; x++) (x, 2),
      ]);
      expect(row, everyElement(_red));
    });

    test('uno sfondo acceso da una media query usa la misura dell’immagine già caricata', () async {
      final recorder = ui.PictureRecorder();
      ui.Canvas(recorder)
        ..drawRect(const ui.Rect.fromLTWH(0, 0, 5, 10), ui.Paint()..color = const ui.Color(_red))
        ..drawRect(const ui.Rect.fromLTWH(5, 0, 5, 10), ui.Paint()..color = const ui.Color(_blue));
      final tile = await recorder.endRecording().toImage(10, 10);
      final doc = LitehtmlDocument(
        '<!DOCTYPE html><style>body{margin:0}img{display:block}'
        '@media (min-width:500px){div{background:url(a)}}</style><div style="height:50px"></div><img src="a">',
        300,
      );
      addTearDown(doc.dispose);
      doc
        ..layout(300)
        ..setImage('a', tile)
        ..layout(600);
      final picture = doc.record();
      final image = await picture.toImage(100, 50);
      final bytes = (await image.toByteData())!;
      int red(int x) => bytes.getUint8((5 * 100 + x) * 4);
      expect([red(2), red(7), red(92), red(97)], [255, 0, 255, 0]);
    });

    test('un bordo tratteggiato lascia vuoti', () async {
      final row = await _colors('<div style="border-top:4px dashed #f00"></div>', [
        for (var x = 10; x < 60; x++) (x, 2),
      ]);
      expect(row, contains(_red));
      expect(row.where((c) => c >> 24 == 0), isNotEmpty);
    });
  });
}
