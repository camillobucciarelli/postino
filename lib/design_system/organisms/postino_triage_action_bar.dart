// ignore: deprecated_member_use
import 'package:flutter/material.dart';

import '../atoms/postino_button.dart';
import '../atoms/postino_focus_ring.dart';
import '../atoms/postino_icon.dart';
import '../tokens/postino_icons.dart';
import '../tokens/postino_swipe_tone.dart';
import '../tokens/postino_theme.dart';
import '../tokens/postino_tokens.dart';
import 'postino_triage_direction.dart';

/// The commands under a card of the Sessione di smistamento (TriageActionBar), the way in for who does not swipe: one
/// button per direction, ← ↓ ↑ →, in the colour of its Azione, with the arrow that teaches the gesture; then
/// [skipLabel] and [replyLabel]. While the card is dragged past the threshold the button of that direction ([active])
/// grows and takes a ring.
class const PostinoTriageActionBar({
  super.key,

  /// L'Azione di ogni direzione.
  required final PostinoTriageActions actions,

  /// Chiamata dal pulsante di una direzione.
  required final void Function(PostinoTriageDirection direction) onAct,

  /// La direzione armata dal trascinamento.
  final PostinoTriageDirection? active,

  /// Nome del comando che passa oltre («Salta»).
  required final String skipLabel,

  /// Passa alla scheda successiva senza Azioni.
  required final VoidCallback onSkip,

  /// Nome del comando che risponde subito («Rispondi ora»).
  required final String replyLabel,

  /// Apre la composizione della risposta.
  required final VoidCallback onReply,
}) extends StatelessWidget {
  /// Crea la barra.
  this;

  @override
  Widget build(BuildContext context) {
    // Large text: two commands per row and the two buttons one over the other, so no word is cut.
    final large = MediaQuery.textScalerOf(context).scale(1) > 1.3;
    const directions = PostinoTriageDirection.values;
    final skip = PostinoButton(
      key: const ValueKey('triage-skip'),
      label: skipLabel,
      onPressed: onSkip,
      variant: PostinoButtonVariant.ghost,
      size: PostinoButtonSize.lg,
    );
    final reply = PostinoButton(
      key: const ValueKey('triage-reply'),
      label: replyLabel,
      onPressed: onReply,
      variant: PostinoButtonVariant.secondary,
      size: PostinoButtonSize.lg,
      icon: PostinoIcons.reply,
    );
    return Padding(
      padding: const EdgeInsets.fromLTRB(PostinoSpacing.s4, PostinoSpacing.s2, PostinoSpacing.s4, PostinoSpacing.s5),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: PostinoSpacing.s3,
        children: [
          if (large) ...[_commands(directions.take(2)), _commands(directions.skip(2))] else _commands(directions),
          if (large) ...[
            reply,
            skip,
          ] else
            Row(
              spacing: PostinoSpacing.s2,
              children: [
                Expanded(child: skip),
                Expanded(flex: 2, child: reply),
              ],
            ),
        ],
      ),
    );
  }

  Widget _commands(Iterable<PostinoTriageDirection> directions) => Row(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      for (final d in directions)
        if (actions[d] case final action?)
          Expanded(
            child: _Command(
              key: ValueKey('triage-${d.name}'),
              direction: d,
              action: action,
              active: d == active,
              onPressed: () => onAct(d),
            ),
          ),
    ],
  );
}

class const _Command({
  super.key,
  required final PostinoTriageDirection direction,
  required final PostinoSwipeAction action,
  required final bool active,
  required final VoidCallback onPressed,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final c = context.pc;
    final (background, foreground) = c.swipe(action.tone);
    final color = active ? c.ink : c.inkMuted;
    const radius = BorderRadius.all(Radius.circular(PostinoRadius.md));
    return Semantics(
      container: true,
      button: true,
      label: action.label,
      onTap: onPressed,
      excludeSemantics: true,
      child: Material(
        type: MaterialType.transparency,
        child: InkWell(
          onTap: onPressed,
          borderRadius: radius,
          child: PostinoFocusRing(
            borderRadius: radius,
            inset: true,
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: PostinoSpacing.s2, horizontal: PostinoSpacing.s0_5),
              child: Column(
                spacing: PostinoSpacing.s2,
                children: [
                  AnimatedScale(
                    scale: active ? 1.08 : 1,
                    duration: PostinoMotion.of(context, PostinoMotion.state),
                    curve: PostinoMotion.standard,
                    child: Container(
                      width: PostinoSize.triageDot,
                      height: PostinoSize.triageDot,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(color: background, shape: BoxShape.circle),
                      foregroundDecoration: active
                          ? BoxDecoration(
                              shape: BoxShape.circle,
                              border: Border.all(
                                color: c.ink,
                                width: PostinoBorder.borderWidthFocus,
                                strokeAlign: BorderSide.strokeAlignOutside,
                              ),
                            )
                          : null,
                      child: PostinoIcon(action.icon, size: PostinoSize.iconLg, color: foreground),
                    ),
                  ),
                  SelectionContainer.disabled(
                    child: Text.rich(
                      TextSpan(
                        children: [
                          WidgetSpan(
                            alignment: PlaceholderAlignment.middle,
                            child: PostinoIcon(direction.arrow, size: PostinoSize.iconSm, color: color),
                          ),
                          TextSpan(text: ' ${action.label}'),
                        ],
                      ),
                      textAlign: TextAlign.center,
                      style: PostinoText.meta.copyWith(color: color),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
