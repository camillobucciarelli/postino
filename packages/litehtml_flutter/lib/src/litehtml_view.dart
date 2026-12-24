import 'dart:async';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/widgets.dart';

import 'litehtml_content.dart';
import 'litehtml_document.dart';
import 'litehtml_exception.dart';
import 'litehtml_images.dart';
import 'litehtml_link_detector.dart';
import 'litehtml_picture_cache.dart';
import 'litehtml_render.dart';
import 'selection_layer.dart';
import 'semantics_layer.dart';

/// Rende [html] con litehtml alla larghezza [width]; l'altezza è quella del contenuto.
///
/// Un contenuto che non ci sta (una newsletter fissa da 600 px su un telefono) si impagina alla sua larghezza e si
/// rimpicciolisce per intero, senza scorrimento laterale; le media query valgono sempre per [width].
///
/// Layout sincrono sull'isolate UI (ADR 0025): un nuovo html crea un nuovo documento, una nuova larghezza rifà solo il
/// layout dello stesso DOM. Se il motore rifiuta l'HTML (non fidato) la vista mostra [errorBuilder], dove il chiamante
/// mette il ripiego.
///
/// Gli `<img>` e gli sfondi CSS si caricano con [imageProvider] e, arrivati, si ridisegnano (con un nuovo layout se cambiano le
/// dimensioni). Uscendo dall'albero la vista libera il DOM e lascia `Picture` e contenuto in
/// [LitehtmlPictureCache.shared].
///
/// Il testo è selezionabile dentro una `SelectionArea` antenata; titoli, paragrafi, link e immagini con `alt` sono
/// nodi Semantics in ordine di documento; Tab raggiunge i link e Invio li attiva.
class const LitehtmlView({
  super.key,
  required final String html,
  required final double width,

  /// Ingrandimento del solo testo (impostazione di accessibilità del sistema).
  final double textScale = 1,
  required final Widget Function(BuildContext context, LitehtmlException error) errorBuilder,

  /// Chiamata con l'`href` (grezzo) di un link toccato o attivato da tastiera e lettore di schermo; null: nessun link
  /// attivo.
  final ValueChanged<String>? onLinkTap,

  /// Nome per i lettori di schermo di un `<img>` senza `src` (immagine bloccata), prima del suo `alt`.
  final String? blockedImageLabel,

  /// Colore dell'anello di focus dei link: l'app passa il token del design system.
  final Color focusColor = const Color(0xFF0B57D0),

  /// Da `src` a immagine; null per non caricarla.
  final ImageProvider? Function(String src) imageProvider = litehtmlImageProvider,
}) extends StatefulWidget {
  @override
  State<LitehtmlView> createState() => _LitehtmlViewState();
}

class _LitehtmlViewState() extends State<LitehtmlView> {
  static final _cache = LitehtmlPictureCache.shared;

  /// Null anche quando la `Picture` viene dalla cache: il DOM si ricrea al primo bisogno.
  LitehtmlDocument? _doc;
  LitehtmlImages? _images;

  /// Larghezza dell'ultimo layout di [_doc].
  double? _laidOut;
  Size _size = Size.zero;
  LitehtmlRender? _shown;
  LitehtmlException? _error;

  /// Un'immagine è arrivata dopo l'ultima `Picture` ([_relayout]: e ne cambia le dimensioni).
  var _stale = false;
  var _relayout = false;

  @override
  void initState() {
    super.initState();
    _show();
  }

  @override
  void didUpdateWidget(LitehtmlView old) {
    super.didUpdateWidget(old);
    if (old.html != widget.html || old.textScale != widget.textScale) {
      _stash(old);
      _disposeDoc();
      _show();
    } else if (old.width != widget.width && _error == null) {
      // Le larghezze intermedie di un ridimensionamento non vanno in cache: la svuoterebbero.
      _drop();
      _show();
    }
  }

  /// La `Picture` di html e larghezza correnti: dalla cache se c'è, altrimenti layout e disegno.
  void _show() {
    _error = null;
    if (_cache.take(widget.html, widget.width, textScale: widget.textScale) case final render?) {
      _shown = render;
      // Un DOM vivo impaginato a un'altra larghezza va rifatto al prossimo _render.
      _laidOut = null;
      return;
    }
    _render();
  }

  void _render() {
    try {
      final doc = _layout();
      _stale = false;
      final old = _shown;
      _shown = (picture: doc.record(), size: _size, content: doc.content(blockedImageLabel: widget.blockedImageLabel));
      old?.picture.dispose();
    } on LitehtmlException catch (e) {
      // Dopo un layout fallito il documento non serve più.
      _disposeDoc();
      _drop();
      _error = e;
    }
  }

  void _drop() {
    _shown?.picture.dispose();
    _shown = null;
  }

  /// Il documento, creato se manca, impaginato alla larghezza corrente.
  LitehtmlDocument _layout() {
    final doc = _doc ??= _create();
    if (_laidOut != widget.width || _relayout) {
      _relayout = false;
      _size = _fit(doc);
      _laidOut = widget.width;
      _images?.load(doc.imageSources);
    }
    return doc;
  }

  /// Impagina a `width`; se il contenuto sborda, di nuovo alla larghezza che gli serve, così anche il resto la usa.
  Size _fit(LitehtmlDocument doc) {
    final width = widget.width;
    final height = doc.layout(width);
    final needed = doc.contentWidth;
    // Sotto il pixel è arrotondamento: rimpicciolire sfocherebbe per niente.
    if (needed <= width + 1) return Size(width, height);
    // Rimpicciolito così non si legge più niente (o la larghezza non è un numero): meglio il motore di ripiego.
    if (!(needed <= width * _maxShrink)) throw const LitehtmlException(LitehtmlFailure.layout);
    final wide = needed.ceilToDouble();
    var full = doc.layout(wide, mediaWidth: width);
    // Con più spazio le immagini crescono e possono sbordare di nuovo: allora restano come alla prima misura.
    if (doc.contentWidth > wide + 1) full = doc.layout(wide, mediaWidth: width, imageWidth: width);
    return Size(math.max(wide, doc.contentWidth), full);
  }

  static const _maxShrink = 10;

  LitehtmlDocument _create() {
    final doc = LitehtmlDocument(widget.html, widget.width, textScale: widget.textScale);
    _laidOut = null;
    _images = LitehtmlImages(widget.imageProvider, (src, info) {
      if (_doc != null && _doc != doc) return;
      if (doc.setImage(src, info.image, scale: info.scale)) _relayout = true;
      if (_stale) return;
      _stale = true;
      // Le immagini arrivate nello stesso evento diventano una sola nuova `Picture`.
      scheduleMicrotask(() {
        if (mounted && _stale && _doc == doc) setState(_render);
      });
    })..load(doc.imageSources);
    return doc;
  }

  /// `href` sotto [p], dai box dei link conservati con la `Picture`: testo e immagini di un link, l'area intera di
  /// un'ancora a blocco o inline-block. Validi anche senza DOM (documento dalla cache). Fra link sovrapposti vince
  /// quello dipinto sopra: livello più alto, a parità l'ultimo nel documento.
  String? _linkAt(Offset p) {
    final render = _shown;
    if (render == null) return null;
    p *= render.size.width / widget.width;
    ContentNode? top;
    for (final link in render.content.links) {
      if (link.rects.any((r) => r.contains(p)) && (top == null || link.layer >= top.layer)) top = link;
    }
    return top?.href;
  }

  /// La `Picture` completa (nessuna immagine in arrivo o fallita: riaprendo si riprova) va in cache, le altre si
  /// liberano.
  void _stash(LitehtmlView of) {
    final render = _shown;
    _shown = null;
    if (render == null) return;
    if ((_images?.complete ?? true) && !_stale) {
      _cache.put(of.html, of.width, render, textScale: of.textScale);
    } else {
      render.picture.dispose();
    }
  }

  void _disposeDoc() {
    _images?.dispose();
    _images = null;
    _doc?.dispose();
    _doc = null;
    _laidOut = null;
    _stale = _relayout = false;
  }

  @override
  void dispose() {
    _stash(widget);
    _disposeDoc();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final error = _error;
    if (error != null) return widget.errorBuilder(context, error);
    final (:picture, :size, :content) = _shown!;
    Widget view = SizedBox.fromSize(
      size: size,
      child: Stack(
        fit: StackFit.expand,
        children: [
          CustomPaint(painter: _PicturePainter(picture)),
          LitehtmlSelectionLayer(content: content),
          LitehtmlSemanticsLayer(content: content, onLinkTap: widget.onLinkTap, focusColor: widget.focusColor),
        ],
      ),
    );
    if (size.width > widget.width) {
      view = SizedBox(
        width: widget.width,
        height: size.height * widget.width / size.width,
        child: FittedBox(alignment: Alignment.topLeft, child: view),
      );
    }
    final onLinkTap = widget.onLinkTap;
    return onLinkTap == null ? view : LitehtmlLinkDetector(linkAt: _linkAt, onTap: onLinkTap, child: view);
  }
}

class _PicturePainter(final ui.Picture picture) extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    canvas
      ..clipRect(Offset.zero & size)
      ..drawPicture(picture);
  }

  @override
  bool shouldRepaint(_PicturePainter old) => old.picture != picture;
}
