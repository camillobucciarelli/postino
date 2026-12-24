import 'package:flutter/widgets.dart';

import '../tokens/postino_tokens.dart';

/// Where the Sessione di smistamento puts the card and its commands: one over the other, centred and no wider than
/// `triage-max-width`; side by side in a window too low for both (a phone on its side).
class const PostinoTriageLayout({
  super.key,

  /// La scheda, che prende lo spazio libero.
  required final Widget card,

  /// I comandi, alti quanto serve.
  required final Widget commands,
}) extends StatelessWidget {
  /// Crea il layout.
  this;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, box) {
      final deck = Padding(
        padding: const EdgeInsets.symmetric(horizontal: PostinoSpacing.s4, vertical: PostinoSpacing.s2),
        child: card,
      );
      final low = box.maxHeight < PostinoSize.triageMinHeight && box.maxWidth > box.maxHeight;
      return Center(
        child: ConstrainedBox(
          constraints: BoxConstraints(maxWidth: PostinoSize.triageMaxWidth * (low ? 2 : 1)),
          child: low
              ? Row(
                  children: [
                    Expanded(child: deck),
                    Expanded(
                      child: Center(child: SingleChildScrollView(child: commands)),
                    ),
                  ],
                )
              : Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Expanded(child: deck),
                    // With very large text the commands scroll before they take the card's half.
                    ConstrainedBox(
                      constraints: BoxConstraints(maxHeight: box.maxHeight * .55),
                      child: SingleChildScrollView(child: commands),
                    ),
                  ],
                ),
        ),
      );
    },
  );
}
