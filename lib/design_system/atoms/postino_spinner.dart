// ignore: deprecated_member_use
import 'package:flutter/material.dart';

import '../tokens/postino_theme.dart';
import '../tokens/postino_tokens.dart';

/// An indeterminate spinner in `brand`, `icon-md` big, read as [label]. With reduced motion a still open arc (#492).
class const PostinoSpinner({
  super.key,

  /// Cosa è in corso, per lo screen reader («Preparazione del modello»).
  required final String label,
}) extends StatelessWidget {
  /// Crea lo spinner.
  this;

  /// How much of the circle the still arc draws: open, so it does not read as done.
  static const _stillArc = .75;

  @override
  Widget build(BuildContext context) => Semantics(
    label: label,
    child: ExcludeSemantics(
      child: SizedBox.square(
        dimension: PostinoSize.iconMd,
        child: CircularProgressIndicator(
          value: MediaQuery.disableAnimationsOf(context) ? _stillArc : null,
          strokeWidth: PostinoBorder.borderWidthFocus,
          color: context.pc.brand,
        ),
      ),
    ),
  );
}
