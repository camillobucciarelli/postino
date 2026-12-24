// HTML fixtures split across lines: the tags are the separators, no whitespace is wanted between fragments.
// ignore_for_file: missing_whitespace_between_adjacent_strings
// Cleaning and remote blocking of HTML bodies (#47, ADR 0007).

import 'package:flutter_test/flutter_test.dart';
import 'package:html/parser.dart' show parse;
import 'package:postino/features/posta/domain/safe_html.dart';

SafeHtml _blocked(String html) => prepareHtml(html, allowRemote: false);

void main() {
  group('cleaning', () {
    for (final tag in [
      '<script>alert(1)</script>',
      '<iframe src="data:text/html,x"></iframe>',
      '<object data="x.swf"></object>',
      '<embed src="data:x">',
      '<input value="x">',
      '<button>Invia</button>',
      '<select><option>Uno</option></select>',
      '<textarea>testo</textarea>',
    ]) {
      test('drops $tag', () {
        final out = _blocked('<p>Ciao</p>$tag').html;
        final name = RegExp(r'<(\w+)').firstMatch(tag)![1]!;
        expect(out, isNot(contains('<$name')));
        expect(out, contains('Ciao'));
      });
    }

    test('drops a form but keeps what it says', () {
      final out = _blocked('<form action="https://evil.example/x"><p>Testo</p><input></form>').html;
      expect(out, isNot(contains('<form')));
      expect(out, isNot(contains('evil')));
      expect(out, contains('<p>Testo</p>'));
    });

    test('drops on* attributes', () {
      final out = _blocked('<p onclick="x()" ONMOUSEOVER="y()" class="c">Ciao</p>').html;
      expect(out.toLowerCase(), isNot(contains('on')));
      expect(out, contains('class="c"'));
    });

    test('drops javascript: URLs, however they are spelled', () {
      final out = _blocked(
        '<a href="javascript:alert(1)">a</a><a href=" JaVa\nScRiPt:x">b</a>'
        '<a href="https://example.com">c</a>',
      ).html;
      expect(out.toLowerCase(), isNot(contains('script')));
      expect(out, contains('href="https://example.com"'));
    });
  });

  group('blocking', () {
    test('img src, http and https and protocol-relative', () {
      for (final src in ['http://t.example/p.gif', 'https://t.example/p.gif', '//t.example/p.gif']) {
        final r = _blocked('<img src="$src" alt="Logo">');
        expect(r.blocked, isTrue, reason: src);
        expect(r.html, isNot(contains('t.example')));
        expect(r.html, contains('alt="Logo"'));
      }
    });

    test('srcset', () {
      final r = _blocked('<img srcset="https://t.example/a.png 1x">');
      expect(r.blocked, isTrue);
      expect(r.html, isNot(contains('t.example')));
    });

    test('url(...) in a style attribute and the background attribute', () {
      final r = _blocked(
        '<table><tr><td style="background: url(\'https://t.example/bg.png\')" '
        'background="https://t.example/bg2.png">x</td></tr></table>',
      );
      expect(r.blocked, isTrue);
      expect(r.html, isNot(contains('t.example')));
    });

    test('url(...), @import and remote fonts in <style>', () {
      final r = _blocked('''
<style>
@import url("https://t.example/a.css");
@font-face { font-family: X; src: url(https://t.example/x.woff2); }
body { background-image: url(//t.example/bg.png); }
</style><p>Ciao</p>''');
      expect(r.blocked, isTrue);
      expect(r.html, isNot(contains('t.example')));
      expect(r.html, contains('font-family: X'));
    });

    test('<link rel=stylesheet>', () {
      final r = _blocked('<link rel="stylesheet" href="https://t.example/a.css"><p>x</p>');
      expect(r.blocked, isFalse);
      expect(r.html, isNot(contains('<link')));
    });

    test('data: passes, and blocks nothing', () {
      const png = 'data:image/png;base64,iVBORw0KGgo=';
      final r = _blocked('<img src="$png"><p style="background: url($png)">x</p>');
      expect(r.blocked, isFalse);
      expect(RegExp('data:image').allMatches(r.html), hasLength(2));
    });

    test('cid: loses its src (a placeholder), and blocks nothing', () {
      final r = _blocked('<img src="cid:logo@x" alt="Logo">');
      expect(r.blocked, isFalse);
      expect(r.html, isNot(contains('cid:')));
      expect(r.html, contains('<img alt="Logo">'));
    });

    test('a body without remote resources blocks nothing', () {
      expect(_blocked('<p><a href="https://x.example">link</a></p>').blocked, isFalse);
    });

    test('allowed, remote resources stay but cleaning still runs', () {
      final r = prepareHtml(
        '<img src="https://t.example/a.png" onload="x()"><script>x()</script>'
        '<img src="cid:a">',
        allowRemote: true,
      );
      expect(r.blocked, isFalse);
      expect(r.html, contains('src="https://t.example/a.png"'));
      expect(r.html, isNot(contains('onload')));
      expect(r.html, isNot(contains('<script')));
      expect(r.html, isNot(contains('cid:')));
    });
  });

  test('<title> is gone, <style> stays (#63)', () {
    final out = _blocked(
      '<html><head><title>Oggetto</title><meta charset="utf-8">'
      '<style>p{color:red}</style></head><body><p>Ciao</p></body></html>',
    ).html;
    expect(out, isNot(contains('Oggetto')));
    expect(out, contains('p{color:red}'));
  });

  test('widths, box and bgcolor of a table are left to the engine', () {
    const table =
        '<table width="100%" bgcolor="#112233" style="width:100%;padding:16px;border-radius:8px"><tbody><tr>'
        '<td style="width:24px" height="16">a</td><td width="80">b</td></tr></tbody></table>';
    expect(_blocked(table).html, contains(table));
  });

  group('CSS rewriting creates no markup (#383)', () {
    for (final html in [
      // Taking out the @import joins `</sty` and `le>`.
      '<style>p{}</sty@import url(//x.example/a.css);le><img src="https://track.example/p.png"></style><p>x</p>',
      '<style>p{}</sty@import "//x.example/a.css";le><img src="https://track.example/p.png"></style>',
      // A url() becoming `none`, a closing tag inside a CSS comment.
      '<style>/* </style> */ p{background:url(//x.example/b.png)}</style><p>x</p>',
      '<sty<style>le>p{}</sty@import url(//x.example/a.css);le><img src=https://track.example/p.png></style>',
    ]) {
      test('no remote image escapes from ${html.substring(0, 40)}…', () {
        final out = _blocked(html).html;
        final doc = parse(out);
        expect(doc.querySelectorAll('img').where((i) => i.attributes.containsKey('src')), isEmpty);
        expect(doc.querySelectorAll('style').map((e) => e.text).join(), isNot(contains('<')));
      });
    }
  });
}
