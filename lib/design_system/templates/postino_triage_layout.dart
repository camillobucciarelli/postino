import 'dart:math' as math;

import 'package:flutter/widgets.dart';

import '../tokens/postino_tokens.dart';

/// Where the Sessione di smistamento puts the card and its commands: one over the other, centred and no wider than
/// `triage-max-width`; side by side in a window too low for both (a phone on its side). A [notice] goes above the card,
/// or above the commands when they are beside it.
class const PostinoTriageLayout({
  super.key,

  /// La scheda, che prende lo spazio libero.
  required final Widget card,

  /// I comandi, alti quanto serve.
  required final Widget commands,

  /// Un avviso, per esempio un PostinoBanner in un PostinoReveal.
  final Widget? notice,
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
                      child: Center(
                        child: SingleChildScrollView(
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [?_padded(notice), commands],
                          ),
                        ),
                      ),
                    ),
                  ],
                )
              : CustomMultiChildLayout(
                  delegate: _Stacked(),
                  children: [
                    if (_padded(notice) case final notice?)
                      LayoutId(
                        id: _Part.notice,
                        child: SingleChildScrollView(child: notice),
                      ),
                    LayoutId(id: _Part.card, child: deck),
                    LayoutId(
                      id: _Part.commands,
                      child: SingleChildScrollView(child: commands),
                    ),
                  ],
                ),
        ),
      );
    },
  );

  static Widget? _padded(Widget? notice) => notice == null
      ? null
      : Padding(
          padding: const EdgeInsets.symmetric(horizontal: PostinoSpacing.s4),
          child: notice,
        );
}

enum _Part() {
  notice,
  card,
  commands,
}

/// The notice and the commands as high as they need, the card the rest. With very large text they scroll before they
/// take the card's share.
class _Stacked() extends MultiChildLayoutDelegate {
  static const _noticeShare = .3;
  static const _commandsShare = .55;

  /// Of the card, when a notice is there too.
  static const _cardShare = .35;

  @override
  void performLayout(Size size) {
    Size lay(_Part part, double maxHeight) =>
        layoutChild(part, BoxConstraints(minWidth: size.width, maxWidth: size.width, maxHeight: maxHeight));
    final height = size.height;
    final notice = hasChild(_Part.notice) ? lay(_Part.notice, height * _noticeShare).height : 0.0;
    final commands = lay(_Part.commands, math.min(height * _commandsShare, height * (1 - _cardShare) - notice)).height;
    layoutChild(_Part.card, BoxConstraints.tight(Size(size.width, height - notice - commands)));
    if (hasChild(_Part.notice)) positionChild(_Part.notice, Offset.zero);
    positionChild(_Part.card, Offset(0, notice));
    positionChild(_Part.commands, Offset(0, height - commands));
  }

  @override
  bool shouldRelayout(_Stacked oldDelegate) => false;
}
