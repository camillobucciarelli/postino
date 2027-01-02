import 'dart:math' as math;

import 'package:flutter/widgets.dart';

import '../atoms/postino_panel_surface.dart';
import '../tokens/postino_theme.dart';
import '../tokens/postino_tokens.dart';

/// A reduced panel: a bar with the [title] of what it holds (the Oggetto of a Bozza) and its [actions]. A click on the
/// title is [onTap] too, for the mouse: the keyboard and the screen reader have the button for it among the [actions].
class const PostinoPanelBar({
  super.key,

  /// Titolo di ciò che il pannello contiene.
  required final String title,

  /// Comandi a fine barra (Ripristina, Ingrandisci, Chiudi).
  required final List<Widget> actions,

  /// Chiamata al clic sul titolo.
  final VoidCallback? onTap,
}) extends StatelessWidget {
  /// Crea la barra del pannello ridotto.
  this;

  /// Its height at the user's text size: 56, more with enlarged text.
  static double heightOf(BuildContext context) {
    final line = PostinoText.label.fontSize! * (PostinoText.label.height ?? 1);
    return math.max(
      PostinoSize.appBarHeight,
      MediaQuery.textScalerOf(context).scale(line).ceilToDouble() + 2 * PostinoSpacing.s2,
    );
  }

  @override
  Widget build(BuildContext context) => SizedBox(
    height: heightOf(context),
    child: PostinoPanelSurface(
      child: Row(
        children: [
          Expanded(
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              excludeFromSemantics: true,
              onTap: onTap,
              child: Padding(
                padding: const EdgeInsetsDirectional.only(start: PostinoSpacing.s4),
                child: Align(
                  alignment: AlignmentDirectional.centerStart,
                  heightFactor: 1,
                  // ponytail: one line, cut as in the rows of the lists: the whole Oggetto is in the panel.
                  child: Text(
                    title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: PostinoText.label.copyWith(color: context.pc.ink),
                  ),
                ),
              ),
            ),
          ),
          ...actions,
          const SizedBox(width: PostinoSpacing.s1),
        ],
      ),
    ),
  );
}
