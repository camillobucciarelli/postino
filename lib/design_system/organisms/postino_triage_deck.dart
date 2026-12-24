import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/gestures.dart' show PointerDeviceKind;
import 'package:flutter/semantics.dart' show CustomSemanticsAction;
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

import '../atoms/postino_fade_switcher.dart';
import '../atoms/postino_focus_ring.dart';
import '../tokens/postino_theme.dart';
import '../tokens/postino_tokens.dart';
import 'postino_triage_card.dart';
import 'postino_triage_direction.dart';

/// The cards of the Sessione di smistamento: the one in front, which follows the finger in four directions, over the
/// edges of the next ones ([behind]). Past a quarter of its width, or a fifth of its height, the card is armed: a light
/// vibration, the Azione's colour, and a release calls [onAct]. When that says the card goes, it flies off that way
/// while the next one ([cardKey] changes) fades in; else, or short of the threshold, it settles back.
/// With reduced motion nothing tilts or flies. The deck keeps the focus from a card to the next, Enter and a tap call
/// [onOpen], and the screen reader hears [semanticLabel] with the [actions] by name.
class const PostinoTriageDeck({
  super.key,

  /// Identità della scheda in primo piano: cambiandola entra la successiva.
  required final Object cardKey,

  /// Disegna la scheda, con l'Azione verso cui si trascina.
  required final PostinoTriageCard Function(PostinoTriageDirection? toward, {required bool armed}) builder,

  /// L'Azione di ogni direzione.
  required final PostinoTriageActions actions,

  /// Le Azioni senza una direzione, per nome: solo per lo screen reader.
  final Map<String, VoidCallback> otherActions = const {},

  /// Chiamata al rilascio oltre la soglia e dallo screen reader; vero se la scheda se ne va.
  required final bool Function(PostinoTriageDirection direction) onAct,

  /// Apre la Conversazione.
  required final VoidCallback onOpen,

  /// Ciò che legge lo screen reader della scheda.
  required final String semanticLabel,

  /// Quante schede restano dietro; se ne vedono al massimo due.
  final int behind = 0,

  /// La direzione armata durante il trascinamento, poi null.
  final ValueChanged<PostinoTriageDirection?>? onArmed,

  /// Il focus della scheda.
  final FocusNode? focusNode,
}) extends StatelessWidget {
  /// Crea il mazzo.
  this;

  @override
  Widget build(BuildContext context) => Semantics(
    container: true,
    button: true,
    label: semanticLabel,
    onTap: onOpen,
    customSemanticsActions: {
      for (final MapEntry(key: direction, value: action) in actions.entries)
        CustomSemanticsAction(label: action.label): () => onAct(direction),
      for (final MapEntry(key: label, value: act) in otherActions.entries) CustomSemanticsAction(label: label): act,
    },
    excludeSemantics: true,
    child: FocusableActionDetector(
      focusNode: focusNode,
      autofocus: true,
      mouseCursor: SystemMouseCursors.click,
      actions: {ActivateIntent: CallbackAction<ActivateIntent>(onInvoke: (_) => onOpen())},
      child: PostinoFocusRing(
        borderRadius: const BorderRadius.all(Radius.circular(PostinoRadius.xl)),
        child: Stack(
          fit: StackFit.expand,
          children: [
            if (behind > 1) const _Ghost(inset: PostinoSpacing.s6, bottom: 0),
            if (behind > 0) const _Ghost(inset: PostinoSpacing.s3, bottom: PostinoSpacing.s2),
            Padding(
              padding: const EdgeInsets.only(bottom: PostinoSpacing.s4),
              child: PostinoFadeSwitcher(
                duration: PostinoMotion.swipeDismiss,
                child: _Draggable(
                  key: ValueKey(cardKey),
                  builder: builder,
                  actions: actions,
                  onAct: onAct,
                  onOpen: onOpen,
                  onArmed: onArmed,
                ),
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

/// The edge of a card behind the one in front.
class const _Ghost({required final double inset, required final double bottom}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Positioned(
    left: inset,
    right: inset,
    bottom: bottom,
    height: PostinoSpacing.s12,
    child: DecoratedBox(
      decoration: BoxDecoration(
        color: context.pc.surfaceRaised,
        border: Border.all(color: context.pc.borderSubtle),
        borderRadius: const BorderRadius.all(Radius.circular(PostinoRadius.xl)),
      ),
    ),
  );
}

class const _Draggable({
  super.key,
  required final PostinoTriageCard Function(PostinoTriageDirection? toward, {required bool armed}) builder,
  required final PostinoTriageActions actions,
  required final bool Function(PostinoTriageDirection direction) onAct,
  required final VoidCallback onOpen,
  required final ValueChanged<PostinoTriageDirection?>? onArmed,
}) extends StatefulWidget {
  @override
  State<_Draggable> createState() => _DraggableState();
}

class _DraggableState() extends State<_Draggable> {
  Offset _drag = Offset.zero;
  bool _dragging = false;

  /// The way it flew off, after a release that takes it away.
  PostinoTriageDirection? _gone;

  /// Where the drag points: the axis it went further along, each measured on its own threshold.
  PostinoTriageDirection? _toward(Size size) {
    if (_drag == Offset.zero) return null;
    final direction = _reach(size, horizontal: true) >= _reach(size, horizontal: false)
        ? (_drag.dx < 0 ? PostinoTriageDirection.left : PostinoTriageDirection.right)
        : (_drag.dy < 0 ? PostinoTriageDirection.up : PostinoTriageDirection.down);
    return widget.actions.containsKey(direction) ? direction : null;
  }

  /// How far the drag is, 1 at the threshold.
  double _reach(Size size, {required bool horizontal}) => horizontal
      ? _drag.dx.abs() / (size.width * PostinoSize.triageThresholdX)
      : _drag.dy.abs() / (size.height * PostinoSize.triageThresholdY);

  PostinoTriageDirection? _armed(Size size) => switch (_toward(size)) {
    final d? when _reach(size, horizontal: d.horizontal) >= 1 => d,
    _ => null,
  };

  void _update(DragUpdateDetails details, Size size) {
    if (_gone != null) return;
    final before = _dragging ? _armed(size) : null;
    setState(() {
      _dragging = true;
      _drag += details.delta;
    });
    final now = _armed(size);
    if (now == before) return;
    widget.onArmed?.call(now);
    if (now != null) {
      unawaited(
        defaultTargetPlatform == TargetPlatform.iOS ? HapticFeedback.selectionClick() : HapticFeedback.lightImpact(),
      );
    }
  }

  void _release(Size size, {required bool act}) {
    if (!_dragging) return;
    final armed = act ? _armed(size) : null;
    widget.onArmed?.call(null);
    final goes = armed != null && widget.onAct(armed);
    if (!mounted) return;
    setState(() {
      _dragging = false;
      if (goes) {
        // With reduced motion it stays where it was let go: the switcher swaps it at once.
        _gone = armed;
      } else {
        _drag = Offset.zero;
      }
    });
  }

  Matrix4 _transform(Size size, Size window, {required bool still}) {
    final to = switch (_gone) {
      _ when still && _gone != null => Offset.zero,
      PostinoTriageDirection.left => Offset(-window.width, _drag.dy),
      PostinoTriageDirection.right => Offset(window.width, _drag.dy),
      PostinoTriageDirection.up => Offset(_drag.dx, -window.height),
      PostinoTriageDirection.down => Offset(_drag.dx, window.height),
      null => _drag,
    };
    // Up to 3 degrees, only sideways.
    final sideways = _gone?.horizontal ?? _toward(size)?.horizontal ?? false;
    final tilt = still || !sideways ? 0.0 : (_drag.dx / size.width).clamp(-1.0, 1.0) * 3 * math.pi / 180;
    return Matrix4.translationValues(to.dx, to.dy, 0)..rotateZ(tilt);
  }

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, box) {
      final size = box.biggest;
      final toward = _gone ?? (_dragging ? _toward(size) : null);
      final still = PostinoMotion.of(context, PostinoMotion.swipeDismiss) == Duration.zero;
      return GestureDetector(
        behavior: HitTestBehavior.opaque,
        // Two fingers on a trackpad scroll: they must never run an Azione. A drag with its button is the mouse's.
        supportedDevices: {...PointerDeviceKind.values}..remove(PointerDeviceKind.trackpad),
        onTap: widget.onOpen,
        onPanUpdate: (d) => _update(d, size),
        onPanEnd: (_) => _release(size, act: true),
        onPanCancel: () => _release(size, act: false),
        child: AnimatedContainer(
          duration: _dragging
              ? Duration.zero
              : PostinoMotion.of(context, _gone == null ? PostinoMotion.swipeSettle : PostinoMotion.swipeDismiss),
          curve: PostinoMotion.swipeRelease,
          transform: _transform(size, MediaQuery.sizeOf(context), still: still),
          transformAlignment: Alignment.center,
          child: widget.builder(toward, armed: _gone != null || (_dragging && _armed(size) != null)),
        ),
      );
    },
  );
}
