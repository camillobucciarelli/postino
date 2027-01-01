// ignore: deprecated_member_use
import 'package:flutter/material.dart';

import '../tokens/postino_theme.dart';
import '../tokens/postino_tokens.dart';

/// A determinate bar ([value] 0–1) or an indeterminate one (null): `brand` on [track], `radius-full`.
/// Read as [label] with its value in steps of 25% («50%»), so a live region around it (a Banner)
/// speaks at the steps, not at every tick. A determinate bar glides to a new [value] (#283), at once with reduced motion;
/// an indeterminate one is then a still piece in the middle of the track, which reads as no percentage (#492).
class const PostinoProgressBar({
  super.key,

  /// Cosa avanza, per lo screen reader («Download del modello»).
  required final String label,

  /// Avanzamento da 0 a 1; nullo se indeterminato.
  final double? value,

  /// Fondo della barra; di default `border-subtle`.
  final Color? track,
}) extends StatelessWidget {
  /// Crea la barra di avanzamento.
  this;

  /// The share of the track the still piece takes.
  static const _stillPiece = 1 / 3;

  @override
  Widget build(BuildContext context) {
    final c = context.pc;
    final v = value;
    Widget bar(double? at) => LinearProgressIndicator(
      value: at,
      minHeight: PostinoSpacing.s1,
      color: c.brand,
      backgroundColor: track ?? c.borderSubtle,
    );
    return Semantics(
      label: label,
      value: v == null ? null : '${(v.clamp(0, 1) * 100) ~/ 25 * 25}%',
      child: ExcludeSemantics(
        child: ClipRRect(
          borderRadius: const BorderRadius.all(Radius.circular(PostinoRadius.full)),
          child: v == null
              ? (MediaQuery.disableAnimationsOf(context) ? _still(c) : bar(null))
              : TweenAnimationBuilder<double>(
                  tween: Tween(end: v),
                  // Linear (PostinoMotion.linear), the default curve.
                  duration: PostinoMotion.of(context, PostinoMotion.state),
                  builder: (context, shown, _) => bar(shown),
                ),
        ),
      ),
    );
  }

  Widget _still(PostinoColors c) => ColoredBox(
    color: track ?? c.borderSubtle,
    child: SizedBox(
      width: double.infinity,
      height: PostinoSpacing.s1,
      child: FractionallySizedBox(
        widthFactor: _stillPiece,
        child: ColoredBox(color: c.brand),
      ),
    ),
  );
}
