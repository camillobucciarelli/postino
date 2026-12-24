import 'package:html/dom.dart';
import 'package:html/parser.dart' show parse;

import 'document_html.dart';

/// An HTML body ready to render (ADR 0007): cleaned, remote resources blocked unless [prepareHtml]
/// was told otherwise. `blocked`: something remote was taken out. The sender's layout is not touched: litehtml reads
/// it as a browser does, and what the fallback engine needs is in `fwfh_html.dart`.
typedef SafeHtml = ({String html, bool blocked});

/// What can run code or post data: gone with its content. A `form` keeps its content, without the form.
const _dropped = {
  'script',
  'iframe',
  'frame',
  'frameset',
  'object',
  'embed',
  'applet',
  'base',
  'input',
  'button',
  'select',
  'textarea',
};

/// Attributes that load a resource.
const _resourceAttributes = {'src', 'srcset', 'background', 'poster'};

/// Attributes that navigate: checked for `javascript:`.
const _urlAttributes = {'href', 'src', 'action', 'formaction', 'background', 'poster', 'xlink:href'};

final _remote = RegExp(r'^\s*(https?:)?//', caseSensitive: false);

/// Some candidate of a `src` or `srcset` is remote.
final _anyRemote = RegExp(r'(^|,)\s*(https?:)?//', caseSensitive: false);
final _cssUrl = RegExp(r'''url\(\s*(['"]?)([^'")]*)\1\s*\)''', caseSensitive: false);
final _cssImport = RegExp(r'''@import\s+(url\()?\s*['"]?\s*(https?:)?//[^;]*;?''', caseSensitive: false);

/// Keeps only `<style>` in the head: fwfh shows a `<title>`.
void dropHeadContent(Document doc) {
  for (final e in doc.head?.children.toList() ?? <Element>[]) {
    if (e.localName != 'style') e.remove();
  }
}

/// Strips whitespace and control characters, which browsers ignore in a scheme (`java\nscript:`).
bool _script(String url) =>
    RegExp('^(javascript|vbscript):', caseSensitive: false).hasMatch(url.replaceAll(RegExp(r'[\x00-\x20]'), ''));

/// Cleans [html] and, unless [allowRemote], blocks every remote (http, https, `//`) resource:
/// `src`/`srcset`/`background`, CSS `url(...)` and `@import` in `style` attributes and `<style>`
/// (fonts too), `<link>`. `data:` stays; `cid:` and local schemes lose their `src` (a placeholder). An `<img>` with
/// only a kept `srcset` gets its first candidate as `src`.
SafeHtml prepareHtml(String html, {required bool allowRemote}) {
  final doc = parse(html);
  var blocked = false;

  String css(String s) {
    if (allowRemote) return s;
    return s
        .replaceAllMapped(_cssImport, (_) {
          blocked = true;
          return '';
        })
        .replaceAllMapped(_cssUrl, (m) {
          if (!_remote.hasMatch(m[2]!)) return m[0]!;
          blocked = true;
          return 'none';
        });
  }

  for (final e in doc.querySelectorAll('*')) {
    final tag = e.localName;
    if (_dropped.contains(tag)) {
      e.remove();
      continue;
    }
    if (tag == 'form') {
      e.replaceWith(DocumentFragment()..nodes.addAll(e.nodes.toList()));
      continue;
    }
    if (tag == 'link') {
      e.remove(); // dropped whatever the consent: not something «Mostra immagini» unlocks
      continue;
    }
    if (tag == 'style') {
      // Taking out `@import`/`url()` can join `</sty` and `le>` into a closing tag, and what follows would become
      // markup the loop never saw. A `<` in CSS is only ever text: escaped (`\3C `), it cannot close the element.
      e.text = css(e.text).replaceAll('<', r'\3C ');
      continue;
    }
    for (final key in e.attributes.keys.toList()) {
      final name = key.toString().toLowerCase();
      final value = e.attributes[key]!;
      if (name.startsWith('on') || (_urlAttributes.contains(name) && _script(value))) {
        e.attributes.remove(key);
      } else if (name == 'style') {
        e.attributes[key] = css(value);
      } else if (_resourceAttributes.contains(name)) {
        final kept = _keep(value, name == 'srcset', allowRemote);
        if (kept == null) {
          if (_anyRemote.hasMatch(value)) blocked = true;
          e.attributes.remove(key);
        }
      }
    }
    // Neither engine reads `srcset`: a `src`-less `<img>` whose `srcset` stayed gets its first candidate as `src`.
    final srcset = e.attributes['srcset'];
    if (tag == 'img' && srcset != null && !e.attributes.containsKey('src')) {
      final first = srcset.split(',').first.trim().split(RegExp(r'\s+')).first;
      if (first.isNotEmpty) e.attributes['src'] = first;
    }
  }
  dropHeadContent(doc);
  return (html: documentHtml(doc), blocked: blocked);
}

/// [value] if it may load: `data:` always, remote only when [allowRemote]; anything else (`cid:`,
/// `file:`, relative) never. A `srcset` loads if every candidate may.
String? _keep(String value, bool srcset, bool allowRemote) {
  bool ok(String url) => url.trimLeft().toLowerCase().startsWith('data:') || (allowRemote && _remote.hasMatch(url));
  if (!srcset) return ok(value) ? value : null;
  // ponytail: a data: URL holding a comma splits wrongly here; such srcsets just stay blocked.
  return value.split(',').every(ok) ? value : null;
}
