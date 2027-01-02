import 'dart:async';

import 'package:flutter/widgets.dart';

import 'postino_panel_scope.dart';

/// Ties what a route shows to the page it was opened from, when it is in another Navigator than that page
/// (PostinoPanelScope.floats): once the page is gone, as when a notification opens another, the route goes too. In the
/// same Navigator Flutter does it by itself. What opens from something shorter-lived than a page says when that is
/// [gone].
class const PostinoPageBound({
  super.key,

  /// La pagina che l'ha aperta, da [pageOf]; nulla se non c'è nulla da legare.
  required final ModalRoute<Object?>? page,

  /// Si completa quando sparisce ciò che l'ha aperta, se può farlo prima della pagina.
  final Future<void>? gone,

  /// Contenuto della route.
  required final Widget child,
}) extends StatefulWidget {
  /// Crea il legame con la pagina.
  this;

  /// The route of [context] when what opens from it goes to the Navigator over the panel, or was opened from one that
  /// did; else null, and the Navigator of the page does all.
  static ModalRoute<Object?>? pageOf(BuildContext context) {
    final over =
        PostinoPanelScope.floats(context) || context.findAncestorWidgetOfExactType<PostinoPageBound>()?.page != null;
    final route = over ? ModalRoute.of(context) : null;
    return route != null && route.isActive ? route : null;
  }

  @override
  State<PostinoPageBound> createState() => _PostinoPageBoundState();
}

class _PostinoPageBoundState() extends State<PostinoPageBound> {
  @override
  void initState() {
    super.initState();
    unawaited(widget.page?.popped.then((_) => _leave()));
    unawaited(widget.gone?.then((_) => _leave()));
  }

  void _leave() {
    if (!mounted) return;
    final route = ModalRoute.of(context);
    if (route != null && route.isActive) Navigator.of(context).removeRoute(route);
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
