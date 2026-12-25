import 'package:html/dom.dart';
import 'package:html/parser.dart' show parse;

/// A cleaned body adapted to flutter_widget_from_html 0.17.4, the fallback engine (ADR 0007). `width`: the widest
/// fixed width the HTML asks for, in px, if any (a 600px newsletter), so the card can scale it down.
typedef FwfhHtml = ({String html, double? width});

final _pixels = RegExp(r'^\s*(\d+(?:\.\d+)?)\s*(?:px)?\s*$');
final _cssWidth = RegExp(r'(?:^|[;\s{])(?:min-)?width\s*:\s*(\d+(?:\.\d+)?)px', caseSensitive: false);
final _cellWidth = RegExp(r'^\s*(min-|max-)?width\s*:', caseSensitive: false);
final _tablePercent = RegExp(r'^\s*width\s*:\s*\d+(\.\d+)?%\s*(!important)?\s*$', caseSensitive: false);

/// Works around what fwfh ignores or breaks in [html], already cleaned by `prepareHtml`. Only for that engine: every
/// change here drops a width or moves a box that litehtml lays out by itself.
FwfhHtml adaptForFwfh(String html) {
  final doc = parse(html);
  _patchFwfh(doc);
  double? width;
  void asks(String? px) {
    if (px == null) return;
    final value = double.parse(px);
    if (width == null || value > width!) width = value;
  }

  for (final e in doc.querySelectorAll('*')) {
    final tag = e.localName;
    if (e.attributes['style'] case final style?) {
      _cssWidth.allMatches(style).forEach((m) => asks(m[1]));
      // fwfh breaks tables: a cell width stays hard (css_sizing.dart:127, so «Status» breaks mid-word) and a
      // `width:100%` table splits columns evenly (html_table.dart:369-396). Browsers treat the first as a minimum and
      // size by content: so drop both, after the measure above. Tables in px stay (scaled down by the card).
      // A one-column table keeps its percentage: fwfh has no columns to split, and without it the table shrinks to
      // its content.
      final cell = tag == 'td' || tag == 'th';
      if (cell || (tag == 'table' && _multiColumn(e))) {
        e.attributes['style'] = _without(style, cell ? _cellWidth : _tablePercent);
      }
    }
    final value = e.attributes['width'];
    if (value == null) continue;
    // fwfh ignores the attribute on a table: a one-column one gets it as style.
    if (tag == 'table' &&
        _percent.hasMatch(value) &&
        !_multiColumn(e) &&
        !_cssWidthDecl.hasMatch(e.attributes['style'] ?? '')) {
      e.attributes['style'] = 'width:${value.trim()};${e.attributes['style'] ?? ''}';
    }
    asks(_pixels.firstMatch(value)?[1]);
  }
  _boxTables(doc);
  return (html: doc.outerHtml, width: width);
}

/// A table with a row of 2+ cells of its own (nested tables don't count).
bool _multiColumn(Element table) => table
    .querySelectorAll('tr')
    .any((r) => _tableOf(r) == table && r.children.where((c) => c.localName == 'td' || c.localName == 'th').length > 1);

Element? _tableOf(Element e) {
  for (var p = e.parent; p != null; p = p.parent) {
    if (p.localName == 'table') return p;
  }
  return null;
}

final _percent = RegExp(r'^\s*\d+(\.\d+)?%\s*$');
final _cssWidthDecl = RegExp(r'(^|;)\s*width\s*:', caseSensitive: false);

/// [style] without the declarations matching [drop].
String _without(String style, RegExp drop) => style.split(';').where((d) => !drop.hasMatch(d)).join(';');

/// The declarations that make a table a card: they move to a wrapping `<div>`.
final _box = RegExp(
  r'^\s*(border(?!-(collapse|spacing))|padding|background|margin|max-width)[\w-]*\s*:',
  caseSensitive: false,
);

/// A visible border, any padding or a radius (not `0`/`none`).
final _hasBox = RegExp(
  r'(^|;)\s*(border(-(top|right|bottom|left))?(-width)?|padding[\w-]*|border-radius)\s*:\s*(?!0(px)?\s*(;|$|!)|none)',
  caseSensitive: false,
);

/// fwfh 0.17.4 draws a table's border inside its padding and drops its radius. A full-width table
/// styled as a card gets its box on a `<div>` (laid out like a browser): the table keeps its width.
/// `max-width` and `margin` go with it, so the card is constrained and centred like the table was.
void _boxTables(Document doc) {
  for (final t in doc.querySelectorAll('table')) {
    final style = t.attributes['style'] ?? '';
    final width =
        RegExp(r'(?:^|;)\s*width\s*:\s*([^;]*)', caseSensitive: false).firstMatch(style)?[1] ?? t.attributes['width'];
    if (!_hasBox.hasMatch(style) ||
        (width != null && !RegExp(r'^\s*100(\.0+)?%\s*(!important)?\s*$').hasMatch(width))) {
      continue;
    }
    final decls = style.split(';');
    t.attributes['style'] = decls.where((d) => !_box.hasMatch(d)).join(';');
    final div = Element.tag('div')..attributes['style'] = decls.where(_box.hasMatch).join(';');
    t.replaceWith(div);
    div.append(t);
  }
}

/// True when the effective `display` of [style] is `none`: comments are ignored, the last
/// declaration wins unless an earlier one is `!important` and the later one is not.
bool _hidden(String style) {
  String? value;
  var important = false;
  for (final d in style.replaceAll(RegExp(r'/\*.*?\*/', dotAll: true), '').split(';')) {
    final m = RegExp(r'^\s*display\s*:\s*(.*?)\s*(!\s*important)?\s*$', caseSensitive: false).firstMatch(d);
    if (m == null) continue;
    final imp = m[2] != null;
    if (important && !imp) continue;
    value = m[1]!.toLowerCase();
    important = imp;
  }
  return value == 'none';
}

/// Patches for what fwfh 0.17.4 ignores, before `_boxTables` moves a card's background.
void _patchFwfh(Document doc) {
  for (final e in doc.querySelectorAll('*').toList()) {
    final style = e.attributes['style'] ?? '';
    // A hidden tracking pixel: customWidgetBuilder (postino_html_card.dart) bypasses display:none.
    if (e.localName == 'img' && _hidden(style)) {
      e.remove();
      continue;
    }
    // fwfh ignores `bgcolor`; put it first so an inline background still wins.
    // fwfh 0.17.4 applies no `<style>` rules (the element is display:none, no stylesheet is parsed),
    // so a stylesheet background can never be overridden here.
    final bg = e.attributes['bgcolor'];
    if (bg != null) e.attributes['style'] = 'background-color:$bg;$style';
    // fwfh ignores cell `height`, and `height:` in CSS is rigid: `min-height` is not.
    final h = e.attributes['height'];
    if ((e.localName == 'td' || e.localName == 'th') && h != null && _pixels.hasMatch(h)) {
      final px = _pixels.firstMatch(h)![1];
      // First, so an explicit inline min-height still wins.
      e.attributes['style'] = 'min-height:${px}px;${e.attributes['style'] ?? ''}';
    }
  }
}
