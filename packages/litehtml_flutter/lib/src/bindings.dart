/// Binding FFI scritti a mano per `src/litehtml_c.h` (asset nativo da `hook/build.dart`).
// Le struct FFI non possono avere costruttori.
// ignore_for_file: use_primary_constructors
@DefaultAsset('package:litehtml_flutter/src/bindings.dart')
library;

import 'dart:ffi';

final class LhRect extends Struct {
  @Float()
  external double x;
  @Float()
  external double y;
  @Float()
  external double w;
  @Float()
  external double h;
}

final class LhBorder extends Struct {
  @Float()
  external double width;
  @Int32()
  external int style;
  @Uint32()
  external int color;
}

final class LhBorders extends Struct {
  external LhRect box;
  external LhBorder left;
  external LhBorder top;
  external LhBorder right;
  external LhBorder bottom;
  @Array(8)
  external Array<Float> radii;
}

/// `lh_layer`: `tile` ripetuto secondo `repeat` ([lhRepeatX], [lhRepeatY]) dentro `clip` e `box` arrotondato.
final class LhLayer extends Struct {
  external LhRect tile;
  external LhRect clip;
  external LhRect box;
  @Array(8)
  external Array<Float> radii;
  @Int32()
  external int repeat;
}

const lhRepeatX = 1;
const lhRepeatY = 2;

final class LhGradient extends Struct {
  @Int32()
  external int radial;
  @Float()
  external double x0;
  @Float()
  external double y0;
  @Float()
  external double x1;
  @Float()
  external double y1;
  @Int32()
  external int count;
  external Pointer<Float> offsets;
  external Pointer<Uint32> colors;
}

final class LhFontMetrics extends Struct {
  @Float()
  external double height;
  @Float()
  external double ascent;
  @Float()
  external double descent;
  @Float()
  external double xHeight;
  @Float()
  external double chWidth;
}

typedef CreateFontFn = Int64 Function(
  Pointer<Char> family,
  Float size,
  Int32 weight,
  Int32 italic,
  Int32 decoration,
  Float letterSpacing,
  Pointer<LhFontMetrics> out,
);
typedef TextWidthFn = Float Function(Pointer<Char> text, Int64 font);
typedef DrawTextFn = Void Function(Pointer<Char> text, Int64 font, Uint32 color, Pointer<LhRect> pos);
typedef FillRectFn = Void Function(Pointer<LhRect> rect, Pointer<LhRect> clip, Pointer<Float> radii, Uint32 color);
typedef DrawBordersFn = Void Function(Pointer<LhBorders> borders);
typedef DrawImageFn = Void Function(Pointer<Char> src, Pointer<LhLayer> layer);
typedef DrawGradientFn = Void Function(Pointer<LhGradient> gradient, Pointer<LhLayer> layer);
typedef SetClipFn = Void Function(Pointer<LhRect> rect, Pointer<Float> radii);
typedef DelClipFn = Void Function();
typedef LoadImageFn = Void Function(Pointer<Char> src);

final class LhCallbacks extends Struct {
  external Pointer<NativeFunction<CreateFontFn>> createFont;
  external Pointer<NativeFunction<TextWidthFn>> textWidth;
  external Pointer<NativeFunction<DrawTextFn>> drawText;
  external Pointer<NativeFunction<FillRectFn>> fillRect;
  external Pointer<NativeFunction<DrawBordersFn>> drawBorders;
  external Pointer<NativeFunction<DrawImageFn>> drawImage;
  external Pointer<NativeFunction<DrawGradientFn>> drawGradient;
  external Pointer<NativeFunction<SetClipFn>> setClip;
  external Pointer<NativeFunction<DelClipFn>> delClip;
  external Pointer<NativeFunction<LoadImageFn>> loadImage;
}

typedef ExportTextFn = Void Function(Pointer<Char> text, Int64 font, Pointer<LhRect> pos);
typedef ExportSeparatorFn = Void Function(Int32 kind);
typedef ExportOpenFn = Void Function(Int32 kind, Int32 level, Pointer<Char> attr, Pointer<LhRect> box);
typedef ExportCloseFn = Void Function();

final class LhExportCallbacks extends Struct {
  external Pointer<NativeFunction<ExportTextFn>> text;
  external Pointer<NativeFunction<ExportSeparatorFn>> separator;
  external Pointer<NativeFunction<ExportOpenFn>> open;
  external Pointer<NativeFunction<ExportCloseFn>> close;
}

/// Separatori e nodi di [lhExport] (`LH_SEP_*`, `LH_NODE_*`).
const lhSepSpace = 0;
const lhSepLine = 1;
const lhSepBreak = 2;
const lhNodeHeading = 0;
const lhNodeLink = 1;
const lhNodeImage = 2;

final class LhDoc extends Opaque {}

/// Byte massimi dell'HTML accettato da [lhCreate] (`LH_MAX_HTML_BYTES`).
const lhMaxHtmlBytes = 4 * 1024 * 1024;

/// Esiti di [lhCreate] (`LH_OK`, `LH_TOO_LARGE`, `LH_FAILED`, `LH_TOO_DEEP`).
const lhOk = 0;
const lhTooLarge = 1;
const lhFailed = 2;
const lhTooDeep = 3;

@Native<Pointer<LhDoc> Function(Pointer<Char>, Size, Float, Float, Pointer<LhCallbacks>, Pointer<Int32>)>(
  symbol: 'lh_create',
)
external Pointer<LhDoc> lhCreate(
  Pointer<Char> html,
  int length,
  double width,
  double textScale,
  Pointer<LhCallbacks> cb,
  Pointer<Int32> status,
);

@Native<Float Function(Pointer<LhDoc>, Float, Float, Float)>(symbol: 'lh_render')
external double lhRender(Pointer<LhDoc> doc, double width, double mediaWidth, double imageWidth);

@Native<Float Function(Pointer<LhDoc>)>(symbol: 'lh_content_width')
external double lhContentWidth(Pointer<LhDoc> doc);

@Native<Void Function(Pointer<LhDoc>)>(symbol: 'lh_draw')
external void lhDraw(Pointer<LhDoc> doc);

@Native<Void Function(Pointer<LhDoc>, Pointer<LhExportCallbacks>)>(symbol: 'lh_export')
external void lhExport(Pointer<LhDoc> doc, Pointer<LhExportCallbacks> cb);

@Native<Void Function(Pointer<LhDoc>)>(symbol: 'lh_destroy')
external void lhDestroy(Pointer<LhDoc> doc);

@Native<Int32 Function(Pointer<LhDoc>, Pointer<Char>, Float, Float)>(symbol: 'lh_set_image_size')
external int lhSetImageSize(Pointer<LhDoc> doc, Pointer<Char> src, double width, double height);
