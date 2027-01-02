// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../atoms/postino_panel_scope.dart';
import '../atoms/postino_panel_side.dart';
import '../atoms/postino_panel_surface.dart';
import '../atoms/postino_selectable.dart';
import '../molecules/postino_panel_bar.dart';
import '../tokens/postino_theme.dart';
import 'postino_panel_geometry.dart';
import 'postino_panel_traversal.dart';
import 'postino_snackbar_host.dart';

export 'postino_panel_geometry.dart';

/// The pages ([child]) and a [panel] floating over them, not modal: there is no barrier and the pages stay in use.
/// It sits in the bottom right corner, [PostinoPanelSize.reduced] to its [bar], or [PostinoPanelSize.enlarged] over the
/// whole window; below 900 it fills it. The [panel] keeps its State (the text being written) across them all: reduced, it
/// is still there, out of sight, of the focus and of the screen reader. While it hides the pages these are out of reach
/// in the same way, and the snackbars show over it; otherwise they show beside or above it.
/// Tab goes to the panel after the pages. Esc with the focus in it calls [onClose].
/// The caller puts this in a Navigator of its own, above the one of the pages, so that the dialogs cover both.
class const PostinoPanelLayout({
  super.key,

  /// Le pagine sotto il pannello.
  required final Widget child,

  /// Nome della regione per lo screen reader.
  required final String label,

  /// Chiamata da Esc con il focus nel pannello.
  required final VoidCallback onClose,

  /// Il fuoco del pannello e della sua barra.
  required final FocusScopeNode focusNode,

  /// Il fuoco sopra tutte le pagine: non lo prende, le raccoglie.
  required final FocusNode pagesFocusNode,

  /// Contenuto del pannello; nullo se non è aperto.
  final Widget? panel,

  /// Barra mostrata al posto del pannello ridotto.
  final Widget? bar,

  /// Misura del pannello.
  final PostinoPanelSize size = PostinoPanelSize.normal,
}) extends StatefulWidget {
  /// Crea il layout con il pannello sopra le pagine.
  this;

  @override
  State<PostinoPanelLayout> createState() => _PostinoPanelLayoutState();
}

class _PostinoPanelLayoutState() extends State<PostinoPanelLayout> {
  /// The panel changes place in the tree when it hides the pages (the snackbars): the key carries its State.
  final _panel = GlobalKey();

  /// The sidebar and the list the panel sits beside.
  // ponytail: never disposed: the lists, going with this, still take theirs back; nothing listens by then.
  final _side = PostinoPanelSide();

  @override
  Widget build(BuildContext context) => PostinoPanelSideScope(
    side: _side,
    child: ListenableBuilder(listenable: _side, builder: (context, _) => _build()),
  );

  Widget _build() => LayoutBuilder(
    builder: (context, box) {
      final geometry = PostinoPanelGeometry(
        window: box.biggest,
        size: widget.size,
        barHeight: PostinoPanelBar.heightOf(context),
        sidebar: _side.sidebar,
        list: _side.list,
      );
      final open = widget.panel != null;
      final covers = open && geometry.covers;
      return PostinoPanelTraversal(
        pages: widget.pagesFocusNode,
        panel: widget.focusNode,
        enabled: open && !covers,
        child: Stack(
          fit: StackFit.expand,
          children: [
            _pages(context, open ? geometry : null),
            if (open)
              // The snackbars of the app show here only while the pages, which show them, are hidden.
              if (covers)
                PostinoSnackbarHost(child: _floating(context, geometry))
              else
                ScaffoldMessenger(child: _floating(context, geometry)),
          ],
        ),
      );
    },
  );

  Widget _pages(BuildContext context, PostinoPanelGeometry? g) {
    final media = MediaQuery.of(context);
    final theme = Theme.of(context);
    final covers = g?.covers ?? false;
    // A reduced panel is a bar like the one of a phone's system: the lists, «Scrivi» and the snackbars clear it.
    final raised = EdgeInsets.only(bottom: g != null && g.size == PostinoPanelSize.reduced ? g.bottom : 0);
    final inset = theme.snackBarTheme.insetPadding ?? postinoSnackbarInset;
    return ExcludeFocus(
      excluding: covers,
      child: ExcludeSemantics(
        excluding: covers,
        child: MediaQuery(
          data: media.copyWith(padding: media.padding + raised, viewPadding: media.viewPadding + raised),
          child: Theme(
            data: theme.copyWith(
              snackBarTheme: theme.snackBarTheme.copyWith(insetPadding: g?.snackbars(inset) ?? inset),
            ),
            child: PostinoPanelScope(
              bottom: g?.bottom ?? 0,
              fabLift: g?.fabLift ?? 0,
              covered: !(ModalRoute.isCurrentOf(context) ?? true),
              hidden: covers,
              child: Focus(focusNode: widget.pagesFocusNode, child: widget.child),
            ),
          ),
        ),
      ),
    );
  }

  Widget _floating(BuildContext context, PostinoPanelGeometry g) {
    final reduced = g.size == PostinoPanelSize.reduced;
    return CallbackShortcuts(
      key: _panel,
      bindings: {const SingleActivator(LogicalKeyboardKey.escape): _escape},
      child: FocusScope.withExternalFocusNode(
        focusScopeNode: widget.focusNode,
        child: Stack(
          fit: StackFit.expand,
          children: [
            // Enlarged, what shows of the pages around it is not in use.
            if (g.covers && !g.fills)
              ModalBarrier(key: const ValueKey('scrim'), dismissible: false, color: context.pc.scrim),
            Positioned.fromRect(
              key: const ValueKey('panel'),
              rect: g.panel,
              child: Offstage(
                offstage: reduced,
                child: TickerMode(
                  enabled: !reduced,
                  child: ExcludeFocus(
                    excluding: reduced,
                    child: _region(PostinoPanelSurface(raised: !g.fills, child: widget.panel!)),
                  ),
                ),
              ),
            ),
            if (reduced)
              Positioned.fromRect(
                key: const ValueKey('bar'),
                rect: g.bar,
                child: _region(widget.bar ?? const SizedBox.shrink()),
              ),
          ],
        ),
      ),
    );
  }

  /// The suggestions of a field, or a selection, take the first Esc.
  void _escape() {
    if (!clearPostinoSelection()) widget.onClose();
  }

  Widget _region(Widget child) =>
      Semantics(container: true, explicitChildNodes: true, label: widget.label, child: child);
}
