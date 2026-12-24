// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_widget_from_html_core/flutter_widget_from_html_core.dart';
import 'package:litehtml_flutter/litehtml_flutter.dart';

import '../atoms/postino_icon.dart';
import '../tokens/postino_icons.dart';
import '../tokens/postino_theme.dart';
import '../tokens/postino_tokens.dart';

/// An HTML message body (ADR 0007), already cleaned. In dark theme it sits on a light rounded
/// «cartoncino», so the colors its sender chose read as meant; in light theme straight on the page.
/// Laid out at the column's width, media queries included; what cannot get that narrow (a 600px newsletter) scales
/// down to fit, never scrolling sideways. Rendered by litehtml (#383), at the system's text scale too; if litehtml
/// refuses the HTML, by flutter_widget_from_html, where an `<img>` without `src` (blocked, or `cid:`) is a
/// placeholder, labelled [blockedImageLabel] and its `alt`. A tap on a link calls [onTapUrl] with its real URL. Whatever the HTML says,
/// either engine loads only `data:` images and, with [allowRemoteImages], http(s) ones (ADR 0007).
class const PostinoHtmlCard({
  super.key,

  /// Corpo HTML già ripulito.
  required final String html,

  /// Chiamata con l'URL reale di un link toccato.
  required final ValueChanged<String> onTapUrl,

  /// The body adapted to the fallback engine, and the fixed width in px it asks for (scaled down if wider than the
  /// column). Called only when litehtml refuses [html]; without it the fallback gets [html] as it is.
  final ({String html, double? width}) Function()? fallbackHtml,

  /// A signature or a quote: `body-quote` in `ink-muted` where the sender set no style.
  final bool quiet = false,

  /// «Immagine bloccata»: what screen readers say for a placeholder, before its `alt`.
  final String? blockedImageLabel,

  /// Remote images may load: the message's images were shown, or its sender is trusted.
  final bool allowRemoteImages = false,
}) extends StatelessWidget {
  /// Crea la scheda per `html`; `onTapUrl` riceve i link toccati.
  this;

  static final _paper = PostinoTheme.light();

  /// Tests that look for the body's text as `Text`/`RichText` widgets or tap it by text: litehtml paints it and
  /// exposes it only through Semantics and its selection layer. True renders with the fallback engine.
  @visibleForTesting
  static bool debugFallbackEngine = false;

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    final body = LayoutBuilder(
      builder: (context, box) {
        final c = context.pc;
        final style = quiet
            ? PostinoText.bodyQuote.copyWith(color: c.inkMuted)
            : PostinoText.body.copyWith(color: c.ink);
        final width = box.maxWidth;
        Widget fallback(BuildContext context) => _fwfh(style, c.inkSubtle, width);
        if (debugFallbackEngine || !width.isFinite || width <= 0) return fallback(context);
        return LitehtmlView(
          // The image rule is part of the document: litehtml caches Pictures by HTML, and one drawn with
          // remote images blocked must not come back once they are allowed (or the other way round).
          html: _page(
            html,
            '${_baseCss(style, c.brand, prose: !html.contains('<table'))}${allowRemoteImages ? '<!-- remote images -->' : ''}',
          ),
          width: width,
          textScale: MediaQuery.textScalerOf(context).scale(style.fontSize!) / style.fontSize!,
          onLinkTap: onTapUrl,
          focusColor: c.focusRing,
          blockedImageLabel: blockedImageLabel,
          imageProvider: (src) => _image(src, allowRemoteImages),
          errorBuilder: (context, _) => fallback(context),
        );
      },
    );
    // Selectable through the Conversazione's SelectionArea (PostinoThreadView).
    return dark
        ? Theme(
            data: _paper,
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: PostinoColors.light.surfaceRaised,
                borderRadius: const BorderRadius.all(Radius.circular(PostinoRadius.md)),
              ),
              child: Padding(padding: const EdgeInsets.all(PostinoSpacing.s4), child: body),
            ),
          )
        : body;
  }

  /// The engine before litehtml: the fallback.
  Widget _fwfh(TextStyle style, Color placeholder, double column) {
    final (html: adapted, width: fixed) = fallbackHtml?.call() ?? (html: html, width: null);
    final content = _html(adapted, style, placeholder);
    if (fixed == null || fixed <= column) return content;
    return FittedBox(
      fit: BoxFit.scaleDown,
      alignment: Alignment.topLeft,
      child: SizedBox(width: fixed, child: content),
    );
  }

  Widget _html(String html, TextStyle style, Color placeholder) => HtmlWidget(
    html,
    factoryBuilder: () => _Factory(allowRemoteImages),
    textStyle: style,
    onTapUrl: (url) {
      onTapUrl(url);
      return true;
    },
    customWidgetBuilder: (e) => e.localName == 'img' && !e.attributes.containsKey('src')
        ? InlineCustomWidget(
            child: _BottomBaseline(
              child: Semantics(
                label: [blockedImageLabel, e.attributes['alt']].nonNulls.where((l) => l.isNotEmpty).join(': '),
                image: true,
                child: PostinoIcon(PostinoIcons.image, size: PostinoSize.iconLg, color: placeholder),
              ),
            ),
          )
        : null,
  );

  static final _doctype = RegExp(r'^\s*<!doctype[^>]*>', caseSensitive: false);

  /// [html] with [head] in front, but after its doctype: before it, the parser would ignore the doctype and lay the
  /// document out in quirks mode (tables that inherit no text style). `package:html` writes a doctype with a public id
  /// without its `PUBLIC` keyword, which means quirks too.
  static String _page(String html, String head) {
    final doctype = _doctype.firstMatch(html)?[0];
    if (doctype == null) return '$head$html';
    return '${doctype.replaceFirst('html "', 'html PUBLIC "')}$head${html.substring(doctype.length)}';
  }

  /// The body's text style and link colour (`brand`, as fwfh draws links) as the page's defaults, before the
  /// sender's own CSS, which wins coming later. The app's line height is for prose: a mail laid out with tables was
  /// drawn on the browser's own, and a taller one stretches it.
  static String _baseCss(TextStyle s, Color link, {required bool prose}) {
    String css(Color c) => 'rgba(${(c.r * 255).round()},${(c.g * 255).round()},${(c.b * 255).round()},${c.a})';
    return '<style>body{margin:0;font-family:"${s.fontFamily}";font-size:${s.fontSize}px;'
        '${prose ? 'line-height:${s.height};' : ''}color:${css(s.color!)}}a{color:${css(link)}}</style>';
  }
}

/// fwfh 0.17.4 sizes a crowded table by its cells' min intrinsic width (html_table.dart:500), which
/// asks every inline widget for a dry baseline. An image, an icon or a scroll view (`<pre>`) has
/// none, and in debug that throws (box.dart:2184, proxy_box.dart:106): fwfh swallows it, but the
/// throw leaves `_computingThisDryBaseline` set along the chain (box.dart:2134, no `finally`), so
/// every later paint and hover throws again: the lag on opening a message.
class _Factory(final bool _allowRemote) extends WidgetFactory {
  @override
  ImageProvider? imageProviderFromNetwork(String url) => _image(url, _allowRemote);

  @override
  ImageProvider? imageProviderFromAsset(String url) => null;

  @override
  ImageProvider? imageProviderFromFileUri(String url) => null;

  @override
  Widget? buildImage(BuildTree tree, ImageMetadata data) => switch (super.buildImage(tree, data)) {
    final w? => _BottomBaseline(child: w),
    null => null,
  };

  @override
  Widget? buildHorizontalScrollView(BuildTree tree, Widget child) =>
      _BottomBaseline(child: super.buildHorizontalScrollView(tree, child) ?? child);
}

/// The image for an engine's `src`, checked again here and not only by `prepareHtml`, so a parser difference
/// between the cleaner and an engine can never load a blocked tracker (ADR 0007): `data:` images always, http(s)
/// and `//` (remote for `prepareHtml` too) only when [allowRemote], nothing else (`cid:` has no content to show).
ImageProvider? _image(String src, bool allowRemote) {
  final url = src.trim().toLowerCase();
  final ok =
      url.startsWith('data:image/') ||
      (allowRemote && (url.startsWith('https://') || url.startsWith('http://') || url.startsWith('//')));
  return ok ? litehtmlImageProvider(src) : null;
}

/// Its baseline at its bottom, where text already puts a box without one (`getDistanceToBaseline`
/// falls back to the height): the same answer dry and laid out, as Flutter checks (box.dart:2127).
class const _BottomBaseline({required super.child}) extends SingleChildRenderObjectWidget {
  @override
  RenderObject createRenderObject(BuildContext context) => _RenderBottomBaseline();
}

class _RenderBottomBaseline() extends RenderProxyBox {
  @override
  double computeDistanceToActualBaseline(TextBaseline baseline) => size.height;

  @override
  double computeDryBaseline(BoxConstraints constraints, TextBaseline baseline) => getDryLayout(constraints).height;
}
