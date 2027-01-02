// ignore: deprecated_member_use
import 'package:flutter/material.dart';

import '../tokens/postino_theme.dart';
import '../tokens/postino_tokens.dart';

/// The sheet of a panel floating over the pages: `composer-bg`, `radius-lg`, a hairline and the shadow of what sits
/// over the content. Not [raised] (the panel takes the whole window) it is flat and square.
class const PostinoPanelSurface({
  super.key,

  /// Contenuto del pannello.
  required final Widget child,

  /// Sollevato sopra la pagina, con angoli e ombra.
  final bool raised = true,
}) extends StatelessWidget {
  /// Crea la superficie del pannello.
  this;

  @override
  Widget build(BuildContext context) {
    final c = context.pc;
    return Material(
      color: c.composerBg,
      elevation: raised ? PostinoElevation.e3 : PostinoElevation.e0,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(raised ? PostinoRadius.lg : 0),
        side: raised ? BorderSide(color: c.borderSubtle) : BorderSide.none,
      ),
      child: child,
    );
  }
}
