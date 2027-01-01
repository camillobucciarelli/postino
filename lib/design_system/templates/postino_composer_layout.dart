import 'dart:math' as math;

// ignore: deprecated_member_use
import 'package:flutter/material.dart';

import '../tokens/postino_theme.dart';
import '../tokens/postino_tokens.dart';

/// The composer: the sender row, the header fields (each with its own hairline) and the editor
/// filling the rest, on `composer-bg` with `space-5` at the sides. The [attachments] sit between the fields and the
/// editor; Tab goes from the last field straight to the editor and its formats, then to them (ADR 0014, #492). The
/// screen reader follows what is on screen.
class const PostinoComposerLayout({
  super.key,

  /// La riga del mittente, in cima.
  required final Widget sender,

  /// I campi di intestazione, ciascuno con il proprio separatore.
  required final List<Widget> fields,

  /// L'editor, che occupa lo spazio rimasto.
  required final Widget editor,

  /// Gli allegati, tra i campi e l'editor; nullo se non ce ne sono.
  final Widget? attachments,
}) extends StatelessWidget {
  /// Crea il layout del compositore con mittente, campi di intestazione ed editor.
  this;

  /// The least height the editor keeps (toolbar and a few lines of text).
  static const minEditorHeight = 200.0;

  @override
  Widget build(BuildContext context) => ColoredBox(
    color: context.pc.composerBg,
    child: Padding(
      padding: const EdgeInsets.symmetric(horizontal: PostinoSpacing.s5),
      // Headers then editor in one scroll: the editor fills what the headers leave, and keeps
      // [minEditorHeight] when a landscape phone or the keyboard leaves less (then everything scrolls).
      child: FocusTraversalGroup(
        policy: OrderedTraversalPolicy(),
        child: CustomScrollView(
          slivers: [
            SliverToBoxAdapter(
              child: Column(
                children: [
                  _tab(0, Column(children: [sender, ...fields])),
                  if (attachments case final a?) _tab(2, a),
                ],
              ),
            ),
            SliverLayoutBuilder(
              builder: (context, c) => SliverToBoxAdapter(
                child: SizedBox(
                  height: math.max(minEditorHeight, c.viewportMainAxisExtent - c.precedingScrollExtent),
                  child: _tab(1, editor),
                ),
              ),
            ),
          ],
        ),
      ),
    ),
  );

  /// [child]'s place in the Tab order.
  static Widget _tab(double order, Widget child) => FocusTraversalOrder(order: NumericFocusOrder(order), child: child);
}
