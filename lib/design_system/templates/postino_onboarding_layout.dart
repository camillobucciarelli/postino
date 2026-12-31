// ignore: deprecated_member_use
import 'package:flutter/material.dart';

import '../atoms/postino_selectable.dart';
import '../tokens/postino_theme.dart';
import '../tokens/postino_tokens.dart';

/// One onboarding step per screen; the welcome uses [title] in `display`, the main action full width at the bottom.
class const PostinoOnboardingLayout({
  super.key,

  /// Titolo del passaggio.
  required final String title,

  /// Testo di spiegazione sotto il titolo.
  required final String message,

  /// Azione principale, a larghezza piena in fondo alla schermata.
  required final Widget primaryAction,

  /// [primaryAction] is a list of rows with margins of its own: it reaches both edges of the step.
  final bool actionEdgeToEdge = false,

  /// Shown above the action, e.g. a `danger` Banner.
  final Widget? error,

  /// A quieter action under the main one (e.g. Segnala un problema).
  final Widget? secondaryAction,
}) extends StatelessWidget {
  /// Crea il layout di un passaggio dell'onboarding.
  this;

  static const _sides = EdgeInsets.symmetric(horizontal: PostinoSpacing.s6);

  @override
  Widget build(BuildContext context) {
    final c = context.pc;
    return Semantics(
      scopesRoute: true,
      explicitChildNodes: true,
      child: Scaffold(
        // On wide windows the step keeps a readable width, centered.
        body: SafeArea(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: PostinoSize.readingMaxWidth),
              // Measured by laying it out, never by intrinsics: those run ahead of a Banner that is opening or closing.
              child: LayoutBuilder(
                builder: (context, box) => SingleChildScrollView(
                  child: ConstrainedBox(
                    constraints: BoxConstraints(minHeight: box.maxHeight),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: PostinoSpacing.s6),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Padding(
                            padding: _sides,
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                const SizedBox(height: PostinoSpacing.s16),
                                // A step replaces the one before in place, with no route: the screen reader still says it.
                                Semantics(
                                  namesRoute: true,
                                  header: true,
                                  child: Text(title, style: PostinoText.display.copyWith(color: c.ink)),
                                ),
                                const SizedBox(height: PostinoSpacing.s2),
                                PostinoSelectable(
                                  child: Text(message, style: PostinoText.body.copyWith(color: c.inkMuted)),
                                ),
                                const SizedBox(height: PostinoSpacing.s6),
                              ],
                            ),
                          ),
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              if (error case final error?) Padding(padding: _sides, child: error),
                              Padding(padding: actionEdgeToEdge ? EdgeInsets.zero : _sides, child: primaryAction),
                              if (secondaryAction case final secondary?) ...[
                                const SizedBox(height: PostinoSpacing.s2),
                                Padding(padding: _sides, child: secondary),
                              ],
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
