// HTML fixtures split across lines: the tags are the separators, no whitespace is wanted between fragments.
// ignore_for_file: missing_whitespace_between_adjacent_strings
// What the fallback engine, flutter_widget_from_html, needs changed in a cleaned body (ADR 0007).

import 'package:flutter_test/flutter_test.dart';
import 'package:html/parser.dart' show parse;
import 'package:postino/features/posta/domain/fwfh_html.dart';

void main() {
  test('width: the widest fixed width asked for, max-width aside', () {
    expect(adaptForFwfh('<p>x</p>').width, isNull);
    expect(
      adaptForFwfh(
        '<table width="600"><tr><td style="width: 640px; max-width: 900px">'
        '<img width="300px"></td></tr></table><div width="100%"></div>',
      ).width,
      640,
    );
  });

  group('table widths (fwfh sizes them badly)', () {
    String style(String html, String tag) => parse(adaptForFwfh(html).html).querySelector(tag)!.attributes['style']!;

    test('td and th lose width, min-width, max-width, keep the rest', () {
      for (final tag in ['td', 'th']) {
        expect(
          style(
            '<table><tr><$tag style="color:red;width:24px;min-width: 1px;'
            'MAX-WIDTH:9px;padding:0">x</$tag></tr></table>',
            tag,
          ),
          'color:red;padding:0',
        );
      }
    });

    test('a multi-column table loses a percentage width, keeps px and the rest', () {
      expect(
        style('<table style="width:100%;background:#eee"><tr><td>x</td><td>y</td></tr></table>', 'table'),
        'background:#eee',
      );
      expect(style('<table style="width: 50% !important"><tr><th>a</th><td>b</td></tr></table>', 'table'), '');
      expect(
        style('<table style="width:600px;color:red"><tr><td>a</td><td>b</td></tr></table>', 'table'),
        'width:600px;color:red',
      );
    });

    group('card tables (#63)', () {
      const card =
          '<table width="100%" border="0" style="padding:16px; border:1px solid #F0F1F2; '
          'border-radius:16px;border-collapse:collapse"><tr><td>testo</td></tr></table>';

      test('the box moves to a wrapping div, the table keeps its width', () {
        final div = parse(adaptForFwfh(card).html).querySelector('div')!;
        expect(div.attributes['style'], contains('border:1px solid #F0F1F2'));
        expect(div.attributes['style'], contains('padding:16px'));
        expect(div.attributes['style'], contains('border-radius:16px'));
        expect(div.attributes['style'], isNot(contains('collapse')));
        final table = div.querySelector('table')!;
        expect(table.parent, div);
        expect(table.attributes['style'], startsWith('width:100%'));
        expect(table.attributes['style'], contains('border-collapse'));
        expect(table.attributes['style'], isNot(contains('padding')));
        expect(table.attributes['style'], isNot(contains('border:')));
        expect(table.attributes['style'], isNot(contains('radius')));
      });

      test('max-width and margin move to the div with the box', () {
        final div = parse(
          adaptForFwfh(
            '<table style="width:100%;max-width:600px;margin:0 auto;border:1px solid red;background:white">'
            '<tr><td>x</td></tr></table>',
          ).html,
        ).querySelector('div')!;
        expect(div.attributes['style'], contains('max-width:600px'));
        expect(div.attributes['style'], contains('margin:0 auto'));
        final t = div.querySelector('table')!.attributes['style'];
        expect(t, isNot(contains('max-width')));
        expect(t, isNot(contains('margin')));
        expect(t, contains('width:100%'));
      });

      test('radius, padding and background alone wrap too', () {
        final div = parse(
          adaptForFwfh(
            '<table style="border-radius:8px;padding:4px;background:#eee">'
            '<tr><td>x</td></tr></table>',
          ).html,
        ).querySelector('div')!;
        expect(div.attributes['style'], contains('background:#eee'));
        expect(div.querySelector('table')!.attributes['style'], '');
      });

      for (final t in [
        '<table style="width:600px;border:1px solid red"><tr><td>x</td></tr></table>',
        '<table width="600" style="padding:8px"><tr><td>x</td></tr></table>',
        '<table style="width:50%;padding:8px"><tr><td>x</td></tr></table>',
        '<table style="color:red;border:0;border-collapse:collapse"><tr><td>x</td></tr></table>',
        '<table style="border:none"><tr><td>x</td></tr></table>',
      ]) {
        test('left alone: $t', () {
          expect(parse(adaptForFwfh(t).html).querySelector('div'), isNull);
        });
      }
    });

    test('a one-column table keeps its percentage width (#63)', () {
      expect(style('<table style="width:100%;color:red"><tr><td>x</td></tr></table>', 'table'), 'width:100%;color:red');
    });

    test('a one-column table with nested multi-column one keeps its width', () {
      final doc = parse(
        adaptForFwfh(
          '<table style="width:100%"><tr><td>'
          '<table style="width:100%"><tr><td>a</td><td>b</td></tr></table>'
          '</td></tr></table>',
        ).html,
      );
      final tables = doc.querySelectorAll('table');
      expect(tables[0].attributes['style'], 'width:100%');
      expect(tables[1].attributes['style'], '');
    });

    test('width="100%" on a one-column table becomes style width (#63)', () {
      expect(style('<table width="100%"><tr><td>x</td></tr></table>', 'table'), startsWith('width:100%'));
      expect(style('<table width="80%" style="color:red"><tr><td>x</td></tr></table>', 'table'), 'width:80%;color:red');
      expect(
        parse(adaptForFwfh('<table width="100%"><tr><td>a</td><td>b</td></tr></table>').html)
            .querySelector('table')!
            .attributes
            .containsKey('style'),
        isFalse,
      );
    });

    test('contentWidth is measured before stripping', () {
      expect(adaptForFwfh('<table><tr><td style="width:640px">x</td></tr></table>').width, 640);
    });
  });

  group('newsletter patches (#67)', () {
    String style(String html, String sel) =>
        parse(adaptForFwfh(html).html).querySelector(sel)!.attributes['style'] ?? '';

    test('bgcolor becomes background-color, inline style wins', () {
      expect(
        style('<table bgcolor="#112233"><tr><td>a</td></tr></table>', 'table'),
        startsWith('background-color:#112233;'),
      );
      expect(
        style(
          '<table><tr><td bgcolor="#112233" style="background-color:red">'
              'a</td></tr></table>',
          'td',
        ),
        'background-color:#112233;background-color:red',
      );
    });

    test('bgcolor of a card table moves to the box div', () {
      final doc = parse(
        adaptForFwfh(
          '<table width="100%" bgcolor="#112233" '
          'style="border:1px solid red"><tr><td>a</td></tr></table>',
        ).html,
      );
      final div = doc.querySelector('div')!;
      expect(div.attributes['style'], contains('background-color:#112233'));
      expect(doc.querySelector('table')!.attributes['style'], isNot(contains('background')));
    });

    test('td height becomes min-height', () {
      final s = style('<table><tr><td height="16" style="font-size:0">&nbsp;</td></tr></table>', 'td');
      expect(s, contains('min-height:16px'));
      expect(s, isNot(contains(RegExp(r'(^|;)\s*height'))));
    });

    test('an explicit inline min-height wins over the height attribute', () {
      final s = style('<table><tr><td height="16" style="min-height:48px">a</td></tr></table>', 'td');
      expect(s.lastIndexOf('min-height:48px'), greaterThan(s.indexOf('min-height:16px')));
    });

    for (final style in ['display:none', 'display:none!important', 'color:red; DISPLAY : NONE !important']) {
      test('hidden img is removed: $style', () {
        final doc = parse(adaptForFwfh('<p>x<img style="$style"><img src="data:image/gif;base64,R0lG"></p>').html);
        expect(doc.querySelectorAll('img'), hasLength(1));
      });
    }

    test('bgcolor is converted even with a <style> background (fwfh ignores it)', () {
      expect(
        style(
          '<style>td{background-color:black}</style>'
              '<table><tr><td bgcolor="white">a</td></tr></table>',
          'td',
        ),
        startsWith('background-color:white;'),
      );
    });

    for (final c in {
      'display:none;display:block': 2,
      '/* display:none */color:red': 2,
      'display:block!important;display:none': 2,
      'display:none!important;display:block': 1,
      'display:block;display:none': 1,
    }.entries) {
      test('effective display of img: ${c.key}', () {
        final doc = parse(adaptForFwfh('<p><img style="${c.key}"><img src="data:image/gif;base64,R0lG"></p>').html);
        expect(doc.querySelectorAll('img'), hasLength(c.value));
      });
    }
  });
}
