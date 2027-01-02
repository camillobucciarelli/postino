import 'dart:math' as math;

import 'package:flutter/widgets.dart';

import '../tokens/postino_tokens.dart';

/// How a panel floats over the pages.
enum PostinoPanelSize() {
  /// In the bottom right corner.
  normal,

  /// Only its bar, in the same corner.
  reduced,

  /// The whole window, less a margin.
  enlarged,
}

/// Where a panel of [size] sits in [window]. Below `breakpoint-list-detail` (900) it takes the whole window, unless it is
/// reduced to its bar, [barHeight] high.
class const PostinoPanelGeometry({
  /// La finestra.
  required final Size window,

  /// La misura scelta dall'utente.
  required final PostinoPanelSize size,

  /// Altezza della barra del pannello ridotto.
  required final double barHeight,

  /// Larghezza della barra laterale mostrata.
  final double sidebar = PostinoSize.sidebarCollapsedWidth,

  /// Larghezza della lista mostrata.
  final double list = PostinoSize.listWidth,
}) {
  /// Calcola la geometria del pannello.
  this;

  /// The gap between the panel and the edges of the window.
  static const margin = PostinoSpacing.s4;

  /// What stays free over the panel: the bar on top of the pages and a snackbar under it.
  static const _top = PostinoSize.appBarHeight + PostinoSpacing.s16;

  /// A snackbar needs this width beside the panel; with less it goes over it.
  static const _snackbarMin = 360.0;

  /// Whether [window] is too narrow for a panel beside something else: open, it fills it.
  static bool fillsWindow(Size window) => window.width < PostinoSize.breakpointListDetail;

  /// Whether a panel of [size] hides the pages of [window]: they are out of reach under it.
  static bool hidesPages(Size window, PostinoPanelSize size) =>
      size != PostinoPanelSize.reduced && (fillsWindow(window) || size == PostinoPanelSize.enlarged);

  /// [fillsWindow], of this window.
  bool get fills => fillsWindow(window);

  /// [hidesPages], of this panel.
  bool get covers => hidesPages(window, size);

  /// What is left beside the sidebar and the list, less the margins.
  double get _free => window.width - sidebar - list - 2 * margin;

  /// The open panel. Beside the list it narrows, so «Scrivi» at the end of the list stays free.
  Rect get panel {
    final all = Offset.zero & window;
    if (fills) return all;
    if (size == PostinoPanelSize.enlarged) return all.deflate(PostinoSpacing.s6);
    final width = _free.clamp(PostinoSize.panelWidthMin, PostinoSize.panelWidth);
    final height = math.max(
      PostinoSize.touchTargetAndroid,
      math.min(PostinoSize.panelHeight, window.height - _top - margin),
    );
    return _corner(Size(width, height));
  }

  /// The bar of the reduced panel.
  Rect get bar => _corner(Size(math.min(PostinoSize.panelBarWidth, window.width - 2 * margin), barHeight));

  /// How much of the bottom of the pages is taken, the gap over it included.
  double get bottom => covers ? 0 : 2 * margin + (size == PostinoPanelSize.reduced ? barHeight : panel.height);

  /// How much «Scrivi» goes up, over the panel: when even the narrowest one does not fit beside the list.
  // ponytail: in the lowest window it just fits under the bar on top of the list; with larger text it may touch it.
  double get fabLift {
    if (covers || size == PostinoPanelSize.reduced || _free >= PostinoSize.panelWidthMin) return 0;
    return panel.height + PostinoSpacing.s2;
  }

  /// What the snackbars of the pages leave free, over [inset]: beside the panel when there is room, else above it.
  EdgeInsets snackbars(EdgeInsets inset) {
    if (covers || size == PostinoPanelSize.reduced) return inset;
    final beside = panel.left - sidebar - margin >= _snackbarMin;
    return beside
        ? inset.copyWith(right: inset.right + panel.width + margin)
        : inset.copyWith(bottom: inset.bottom + panel.height + margin);
  }

  Rect _corner(Size s) =>
      Rect.fromLTWH(window.width - margin - s.width, window.height - margin - s.height, s.width, s.height);
}
