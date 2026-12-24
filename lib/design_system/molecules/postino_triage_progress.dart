import 'package:flutter/widgets.dart';

import '../atoms/postino_icon_button.dart';
import '../atoms/postino_progress_bar.dart';
import '../tokens/postino_icons.dart';
import '../tokens/postino_theme.dart';
import '../tokens/postino_tokens.dart';

/// The top of the Sessione di smistamento (TriageProgress): the way out, where the user is («7 di 12») over a bar of
/// what is done, and Annulla.
class const PostinoTriageProgress({
  super.key,

  /// A che punto è, a parole («7 di 12»).
  required final String label,

  /// Quota già smistata, da 0 a 1.
  required final double value,

  /// Nome della barra per lo screen reader.
  required final String progressLabel,

  /// Nome del pulsante che esce.
  required final String exitLabel,

  /// Esce dalla Sessione.
  required final VoidCallback onExit,

  /// Nome del pulsante Annulla.
  required final String undoLabel,

  /// Annulla l'ultima Azione; nullo sulla prima scheda.
  required final VoidCallback? onUndo,
}) extends StatelessWidget {
  /// Crea la barra.
  this;

  @override
  Widget build(BuildContext context) => ConstrainedBox(
    constraints: const BoxConstraints(minHeight: PostinoSize.appBarHeight),
    child: Padding(
      padding: const EdgeInsets.symmetric(horizontal: PostinoSpacing.s2),
      child: Row(
        spacing: PostinoSpacing.s1,
        children: [
          PostinoIconButton(
            key: const ValueKey('triage-exit'),
            icon: PostinoIcons.close,
            label: exitLabel,
            onPressed: onExit,
          ),
          Expanded(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              spacing: PostinoSpacing.s2,
              children: [
                SelectionContainer.disabled(
                  child: Text(
                    label,
                    textAlign: TextAlign.center,
                    style: PostinoText.label.copyWith(
                      color: context.pc.ink,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                ),
                ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 200),
                  child: PostinoProgressBar(label: progressLabel, value: value),
                ),
              ],
            ),
          ),
          PostinoIconButton(
            key: const ValueKey('triage-undo'),
            icon: PostinoIcons.undo,
            label: undoLabel,
            onPressed: onUndo,
          ),
        ],
      ),
    ),
  );
}
