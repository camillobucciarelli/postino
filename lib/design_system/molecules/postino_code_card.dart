// ignore: deprecated_member_use
import 'package:flutter/material.dart';

import '../atoms/postino_button.dart';
import '../atoms/postino_selectable.dart';
import '../tokens/postino_icons.dart';
import '../tokens/postino_theme.dart';
import '../tokens/postino_tokens.dart';

/// A short code to copy, big, above the body of the message that brought it (#466): its [title], the [code], which
/// can be selected, and one button. The button goes under the code where they do not fit side by side.
class const PostinoCodeCard({
  super.key,

  /// Che cos'è («Codice di accesso»).
  required final String title,

  /// Il codice come si mostra, con lo spazio a metà.
  required final String code,

  /// The code as a screen reader says it, one character at a time.
  required final String codeSemanticLabel,

  /// Verbo del pulsante («Copia ed elimina»).
  required final String actionLabel,

  /// Chiamata al tocco del pulsante.
  required final VoidCallback onCopy,
}) extends StatelessWidget {
  /// Crea la scheda del codice.
  this;

  @override
  Widget build(BuildContext context) {
    final c = context.pc;
    return PostinoSelectable(
      child: Semantics(
        container: true,
        child: Container(
          padding: const EdgeInsets.all(PostinoSpacing.s4),
          decoration: BoxDecoration(
            color: c.brandSubtle,
            borderRadius: const BorderRadius.all(Radius.circular(PostinoRadius.md)),
          ),
          child: Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: PostinoSpacing.s4,
            runSpacing: PostinoSpacing.s3,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(title, style: PostinoText.labelSm.copyWith(color: c.inkMuted)),
                  Text(
                    code,
                    semanticsLabel: codeSemanticLabel,
                    style: PostinoText.accessCode.copyWith(color: c.ink),
                  ),
                ],
              ),
              PostinoButton(label: actionLabel, onPressed: onCopy, icon: PostinoIcons.copy, size: PostinoButtonSize.lg),
            ],
          ),
        ),
      ),
    );
  }
}
