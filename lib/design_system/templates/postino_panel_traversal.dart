import 'package:flutter/widgets.dart';

/// Tab between the pages ([child]) and the [panel] over them (ADR 0014): from the last stop of the page in front to the
/// first of the panel, from its last to the first of the page; Maiusc+Tab the other way. Inside each, and while
/// [enabled] is false, Tab works as everywhere. The pages have a Navigator of their own, whose scope keeps Tab inside
/// it: no order of the focus can lead out.
class const PostinoPanelTraversal({
  super.key,

  /// Le pagine e il pannello.
  required final Widget child,

  /// Il fuoco sopra tutte le pagine.
  required final FocusNode pages,

  /// Il fuoco del pannello.
  required final FocusScopeNode panel,

  /// Se il pannello è aperto accanto alle pagine.
  required final bool enabled,
}) extends StatelessWidget {
  /// Crea il passaggio di Tab tra pagine e pannello.
  this;

  @override
  Widget build(BuildContext context) => Actions(
    actions: {NextFocusIntent: _NextAcross(_cross), PreviousFocusIntent: _PreviousAcross(_cross)},
    child: child,
  );

  /// Moves the focus to the other side when it is at the edge of its own; false: it is not.
  bool _cross({required bool forward}) {
    final from = primaryFocus;
    if (!enabled || from == null || from is FocusScopeNode) return false;
    final page = _pageScope();
    final (scope, other) = panel.hasFocus ? (panel, page) : (page, panel);
    // In a scope inside the page (a menu) Tab stays there.
    if (scope == null || other == null || from.enclosingScope != scope) return false;
    if (_edge(scope, last: forward) != from) return false;
    final to = _edge(other, last: !forward);
    // The scope itself: there is nothing to stop at.
    if (to is FocusScopeNode) return false;
    to.requestFocus();
    final context = to.context;
    if (context != null) {
      Scrollable.ensureVisible(
        context,
        alignmentPolicy: forward
            ? ScrollPositionAlignmentPolicy.keepVisibleAtEnd
            : ScrollPositionAlignmentPolicy.keepVisibleAtStart,
      ).ignore();
    }
    return true;
  }

  /// The scope of the page in front.
  FocusScopeNode? _pageScope() {
    for (final node in pages.traversalDescendants) {
      final context = node.context;
      if (context != null && (ModalRoute.of(context)?.isCurrent ?? true)) return FocusScope.of(context);
    }
    return null;
  }

  FocusNode _edge(FocusScopeNode scope, {required bool last}) {
    final policy = FocusTraversalGroup.of(scope.context!);
    return last
        ? policy.findLastFocus(scope, ignoreCurrentFocus: true)
        : policy.findFirstFocus(scope, ignoreCurrentFocus: true) ?? scope;
  }
}

class _NextAcross(final bool Function({required bool forward}) _cross) extends NextFocusAction {
  @override
  bool invoke(NextFocusIntent intent) => _cross(forward: true) || super.invoke(intent);
}

class _PreviousAcross(final bool Function({required bool forward}) _cross) extends PreviousFocusAction {
  @override
  bool invoke(PreviousFocusIntent intent) => _cross(forward: false) || super.invoke(intent);
}
