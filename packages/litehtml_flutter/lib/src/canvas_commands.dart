import 'dart:ffi';
import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'bindings.dart';
import 'font_set.dart';

/// Esegue sul `Canvas` corrente i comandi di disegno emessi da litehtml.
class CanvasCommands(final FontSet _fonts) {
  ui.Canvas? _canvas;

  /// Tratti ancora disponibili per i bordi a punti o tratti di questo disegno.
  var _dashesLeft = 0;

  /// Il disegno che segue va su [canvas], fino a [end].
  void begin(ui.Canvas canvas) {
    _canvas = canvas;
    _dashesLeft = _maxDashes;
  }

  void end() => _canvas = null;

  /// Immagini caricate per `src`; quelle che mancano sono rettangoli grigi.
  final images = <String, ui.Image>{};

  static const _imageGrey = ui.Color(0xFFD0D0D0);

  void drawText(String text, int font, int color, LhRect pos) {
    final (paragraph, baseline) = _fonts.paragraph(text, font, ui.Color(color));
    final y = pos.y + pos.h - _fonts.descent(font) - baseline;
    _canvas!.drawParagraph(paragraph, ui.Offset(pos.x, y));
  }

  void fillRect(LhRect rect, LhRect clip, Pointer<Float> radii, int color) {
    final c = _canvas!;
    final r = _rect(rect);
    final clipRect = _rect(clip);
    final paint = ui.Paint()..color = ui.Color(color);
    final needsClip = !_contains(clipRect, r);
    if (needsClip) {
      c
        ..save()
        ..clipRect(clipRect);
    }
    if (_isZero(radii)) {
      c.drawRect(r, paint);
    } else {
      c.drawRRect(_rrect(r, radii), paint);
    }
    if (needsClip) c.restore();
  }

  /// Un `<img>` o uno sfondo CSS caricato; un `<img>` che manca è un rettangolo grigio.
  // ponytail: un <img> riempie il riquadro (niente object-fit).
  void drawImage(String src, LhLayer layer) {
    final image = images[src];
    final tile = _rect(layer.tile);
    _clipped(layer, tile, (c, area) {
      if (image == null) {
        c.drawRect(tile, ui.Paint()..color = _imageGrey);
        return;
      }
      final paint = ui.Paint()..filterQuality = ui.FilterQuality.medium;
      if (layer.repeat == 0) {
        final source = ui.Rect.fromLTWH(0, 0, image.width.toDouble(), image.height.toDouble());
        c.drawImageRect(image, source, tile, paint);
        return;
      }
      // Un solo rettangolo qualunque sia il numero di copie: il contenuto non è fidato e il disegno gira sull'isolate UI.
      final toTile = Float64List(16)
        ..[0] = tile.width / image.width
        ..[5] = tile.height / image.height
        ..[10] = 1
        ..[12] = tile.left
        ..[13] = tile.top
        ..[15] = 1;
      const repeated = ui.TileMode.repeated;
      paint.shader = ui.ImageShader(image, repeated, repeated, toTile, filterQuality: ui.FilterQuality.medium);
      final x = layer.repeat & lhRepeatX != 0 ? area : tile;
      final y = layer.repeat & lhRepeatY != 0 ? area : tile;
      c.drawRect(ui.Rect.fromLTRB(x.left, y.top, x.right, y.bottom), paint);
    });
  }

  /// Sfumatura CSS lineare o radiale.
  void drawGradient(LhGradient g, LhLayer layer) {
    final tile = _rect(layer.tile);
    final colors = [for (var i = 0; i < g.count; i++) ui.Color(g.colors[i])];
    final stops = [for (var i = 0; i < g.count; i++) g.offsets[i].clamp(0.0, 1.0)];
    // CSS ammette un solo colore e punti fuori ordine; Gradient no.
    for (var i = 1; i < stops.length; i++) {
      if (stops[i] < stops[i - 1]) stops[i] = stops[i - 1];
    }
    final paint = ui.Paint();
    final ry = g.y1;
    if (colors.length < 2 || (g.radial != 0 && (g.x1 <= 0 || ry <= 0))) {
      paint.color = colors.last;
    } else if (g.radial == 0) {
      paint.shader = ui.Gradient.linear(ui.Offset(g.x0, g.y0), ui.Offset(g.x1, g.y1), colors, stops);
    } else {
      // Un'ellisse è un cerchio di raggio x schiacciato in verticale attorno al centro.
      final sy = ry / g.x1;
      final squash = Float64List(16)
        ..[0] = 1
        ..[5] = sy
        ..[10] = 1
        ..[13] = g.y0 * (1 - sy)
        ..[15] = 1;
      paint.shader = ui.Gradient.radial(ui.Offset(g.x0, g.y0), g.x1, colors, stops, ui.TileMode.clamp, squash);
    }
    _clipped(layer, tile, (c, area) => c.drawRect(layer.repeat == 0 ? tile : area, paint));
  }

  /// Disegna dentro `clip` e il riquadro arrotondato di [layer]; `area` è la parte da coprire.
  void _clipped(LhLayer layer, ui.Rect tile, void Function(ui.Canvas c, ui.Rect area) draw) {
    final area = _rect(layer.clip).intersect(_rect(layer.box));
    if (area.isEmpty || tile.isEmpty) return;
    final radii = [for (var i = 0; i < 8; i++) layer.radii[i]];
    final c = _canvas!
      ..save()
      ..clipRect(area);
    if (radii.any((r) => r > 0)) c.clipRRect(_rounded(_rect(layer.box), radii));
    draw(c, area);
    c.restore();
  }

  /// Bordi per lato; con i raggi, dentro l'anello arrotondato.
  // ponytail: double, groove… disegnati pieni; lati diversi a punti o tratti con raggi senza curve.
  void drawBorders(LhBorders b) {
    final c = _canvas!;
    final box = _rect(b.box);
    final sides = [b.left, b.top, b.right, b.bottom];
    bool visible(LhBorder s) => s.width > 0 && s.style > 1; // 0 none, 1 hidden
    if (!sides.any(visible)) return;
    final uniform = sides.every((s) => visible(s) && s.width == b.left.width && s.color == b.left.color);
    final hasRadius = List.generate(8, (i) => b.radii[i]).any((v) => v > 0);
    final broken = uniform && _isBroken(b.left.style);
    if (broken) {
      final half = b.left.width / 2;
      final path = ui.Path()..addRRect(_rounded(box, [for (var i = 0; i < 8; i++) b.radii[i]]).deflate(half));
      _drawBroken(path, b.left);
      return;
    }
    if (uniform && hasRadius) {
      final outer = _rounded(box, [for (var i = 0; i < 8; i++) b.radii[i]]);
      c.drawDRRect(outer, outer.deflate(b.left.width), ui.Paint()..color = ui.Color(b.left.color));
      return;
    }
    void side(LhBorder s, ui.Rect r) {
      if (!visible(s)) return;
      if (!_isBroken(s.style)) {
        c.drawRect(r, ui.Paint()..color = ui.Color(s.color));
      } else if (r.width >= r.height) {
        _drawBroken(
          ui.Path()
            ..moveTo(r.left, r.center.dy)
            ..lineTo(r.right, r.center.dy),
          s,
        );
      } else {
        _drawBroken(
          ui.Path()
            ..moveTo(r.center.dx, r.top)
            ..lineTo(r.center.dx, r.bottom),
          s,
        );
      }
    }

    if (hasRadius && !sides.any((s) => visible(s) && _isBroken(s.style))) {
      _drawRing(b, box, [for (final s in sides) visible(s) ? s.width : 0]);
      return;
    }
    side(b.top, ui.Rect.fromLTWH(box.left, box.top, box.width, b.top.width));
    side(b.bottom, ui.Rect.fromLTWH(box.left, box.bottom - b.bottom.width, box.width, b.bottom.width));
    side(b.left, ui.Rect.fromLTWH(box.left, box.top, b.left.width, box.height));
    side(b.right, ui.Rect.fromLTWH(box.right - b.right.width, box.top, b.right.width, box.height));
  }

  /// Lati diversi con angoli arrotondati: ogni lato è un trapezio (gli angoli si dividono sulla diagonale fra bordo
  /// esterno e interno) ritagliato sull'anello. [widths]: sinistra, alto, destra, basso.
  void _drawRing(LhBorders b, ui.Rect box, List<double> widths) {
    final [left, top, right, bottom] = widths;
    final radii = [for (var i = 0; i < 8; i++) b.radii[i]];
    double less(double radius, double width) => math.max(0, radius - width);
    final inner = ui.Rect.fromLTRB(
      box.left + left,
      box.top + top,
      math.max(box.left + left, box.right - right),
      math.max(box.top + top, box.bottom - bottom),
    );
    final ring = ui.Path()
      ..fillType = ui.PathFillType.evenOdd
      ..addRRect(_rounded(box, radii))
      ..addRRect(
        _rounded(inner, [
          less(radii[0], left), less(radii[1], top), //
          less(radii[2], right), less(radii[3], top),
          less(radii[4], right), less(radii[5], bottom),
          less(radii[6], left), less(radii[7], bottom),
        ]),
      );
    final c = _canvas!
      ..save()
      ..clipPath(ring);
    // Le diagonali si allungano finché i due trapezi opposti non si toccano.
    final scale = math.min(
      left + right > 0 ? box.width / (left + right) : double.infinity,
      top + bottom > 0 ? box.height / (top + bottom) : double.infinity,
    );
    final tl = ui.Offset(box.left + left * scale, box.top + top * scale);
    final tr = ui.Offset(box.right - right * scale, box.top + top * scale);
    final br = ui.Offset(box.right - right * scale, box.bottom - bottom * scale);
    final bl = ui.Offset(box.left + left * scale, box.bottom - bottom * scale);
    void side(LhBorder s, double width, List<ui.Offset> points) {
      if (width > 0) c.drawPath(ui.Path()..addPolygon(points, true), ui.Paint()..color = ui.Color(s.color));
    }

    side(b.top, top, [box.topLeft, box.topRight, tr, tl]);
    side(b.bottom, bottom, [box.bottomRight, box.bottomLeft, bl, br]);
    side(b.left, left, [box.bottomLeft, box.topLeft, tl, bl]);
    side(b.right, right, [box.topRight, box.bottomRight, br, tr]);
    c.restore();
  }

  static bool _isBroken(int style) => style == _dotted || style == _dashed;

  /// `litehtml::border_style`.
  static const _dotted = 2;
  static const _dashed = 3;

  /// Il contorno [path] a punti o a tratti, finché ne restano ([_maxDashes] per disegno: il contenuto non è
  /// fidato), poi pieno.
  void _drawBroken(ui.Path path, LhBorder border) {
    final w = border.width;
    final dotted = border.style == _dotted;
    final paint = ui.Paint()
      ..color = ui.Color(border.color)
      ..style = ui.PaintingStyle.stroke
      ..strokeWidth = w
      ..strokeCap = dotted && w > 2 ? ui.StrokeCap.round : ui.StrokeCap.butt;
    // Tratti di 2 spessori (almeno 3 px) come nei browser; un punto tondo è un tratto quasi nullo con la testa tonda.
    final on = dotted ? (w > 2 ? 0.01 : w) : math.max(2 * w, 3);
    final step = dotted ? 2 * w : 2 * on;
    for (final metric in path.computeMetrics()) {
      final count = math.max(1, (metric.length / step).round());
      if (count > _dashesLeft) {
        _canvas!.drawPath(path, paint);
        return;
      }
      _dashesLeft -= count;
      final gap = metric.length / count;
      for (var i = 0; i < count; i++) {
        _canvas!.drawPath(metric.extractPath(i * gap, i * gap + math.min(on, gap)), paint);
      }
    }
  }

  static const _maxDashes = 20000;

  void setClip(LhRect rect, Pointer<Float> radii) {
    final c = _canvas!..save();
    final r = _rect(rect);
    _isZero(radii) ? c.clipRect(r) : c.clipRRect(_rrect(r, radii));
  }

  void delClip() => _canvas!.restore();

  static ui.Rect _rect(LhRect r) => ui.Rect.fromLTWH(r.x, r.y, r.w, r.h);

  static bool _contains(ui.Rect outer, ui.Rect inner) =>
      outer.left <= inner.left && outer.top <= inner.top && outer.right >= inner.right && outer.bottom >= inner.bottom;

  static bool _isZero(Pointer<Float> radii) {
    for (var i = 0; i < 8; i++) {
      if (radii[i] != 0) return false;
    }
    return true;
  }

  static ui.RRect _rrect(ui.Rect r, Pointer<Float> radii) => _rounded(r, [for (var i = 0; i < 8; i++) radii[i]]);

  /// [radii] in ordine CSS: x e y di alto-sinistra, alto-destra, basso-destra, basso-sinistra.
  static ui.RRect _rounded(ui.Rect r, List<double> radii) => ui.RRect.fromRectAndCorners(
    r,
    topLeft: ui.Radius.elliptical(radii[0], radii[1]),
    topRight: ui.Radius.elliptical(radii[2], radii[3]),
    bottomRight: ui.Radius.elliptical(radii[4], radii[5]),
    bottomLeft: ui.Radius.elliptical(radii[6], radii[7]),
  );
}
