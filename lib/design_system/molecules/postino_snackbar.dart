import 'dart:async';

// ignore: deprecated_member_use
import 'package:flutter/material.dart';

import '../atoms/postino_button.dart';
import '../atoms/postino_selectable.dart';
import '../tokens/postino_theme.dart';
import '../tokens/postino_tokens.dart';

/// Undo snackbar: a message, a countdown and one action (none when there is nothing to take back); the content of a
/// Material SnackBar. The action sits in the content (not in SnackBar.action), so the component owns its styling and
/// focus.
class const PostinoSnackbar({
  super.key,

  /// Cosa è appena successo («Messaggio archiviato»).
  required final String message,

  /// Nome dell'azione (Annulla); nullo senza azione.
  final String? actionLabel,

  /// Chiamata all'azione; nulla senza azione.
  final VoidCallback? onAction,

  /// When the action stops being available; the countdown shows the whole seconds left to it. Null: no countdown,
  /// the snackbar stays [lingers] (a failure to report, with its action to retry).
  final DateTime? until,

  /// The clock the countdown reads (the app's, so a test can move it).
  final DateTime Function() now = DateTime.now,
}) extends StatefulWidget {
  /// Crea lo snackbar con il conto alla rovescia fino a `until`.
  this;

  /// How long a snackbar without a countdown stays.
  static const lingers = Duration(seconds: 15);

  /// Shows it through the nearest ScaffoldMessenger, replacing the one on screen (a second Annulla never
  /// waits behind the first); returns the controller so the caller can dismiss it. The ones [queue]d wait for it.
  static ScaffoldFeatureController<SnackBar, SnackBarClosedReason> show(
    BuildContext context, {
    required String message,
    required String actionLabel,
    required VoidCallback onAction,
    DateTime? until,
    DateTime Function() now = DateTime.now,
  }) {
    final messenger = ScaffoldMessenger.of(context)..removeCurrentSnackBar();
    final shown = _present(messenger, message, actionLabel, onAction, until, now);
    _shown[messenger] = shown;
    unawaited(
      shown.closed.then((_) {
        if (!identical(_shown[messenger], shown)) return;
        _shown[messenger] = null;
        _next(messenger);
      }),
    );
    return shown;
  }

  /// Like [show], but it waits for the one on screen and for any [show]n meanwhile, which go first (a failure never
  /// takes away an Annulla still in its window, nor delays a later one); the waiting ones show in order. Without an
  /// action it only says what happened.
  static void queue(BuildContext context, {required String message, String? actionLabel, VoidCallback? onAction}) {
    final messenger = ScaffoldMessenger.of(context);
    (_waiting[messenger] ??= []).add(() => _present(messenger, message, actionLabel, onAction, null, DateTime.now));
    _next(messenger);
  }

  /// Per messenger: the one [show]n still on screen, and the [queue]d ones not handed to it yet.
  static final _shown = Expando<ScaffoldFeatureController<SnackBar, SnackBarClosedReason>>();
  static final _waiting = Expando<List<ScaffoldFeatureController<SnackBar, SnackBarClosedReason> Function()>>();

  /// Hands the next waiting one to [messenger] unless one [show]n is on screen; the one after it, when it closes.
  static void _next(ScaffoldMessengerState messenger) {
    final waiting = _waiting[messenger];
    if (!messenger.mounted || _shown[messenger] != null || waiting == null || waiting.isEmpty) return;
    unawaited(waiting.removeAt(0)().closed.then((_) => _next(messenger)));
  }

  static ScaffoldFeatureController<SnackBar, SnackBarClosedReason> _present(
    ScaffoldMessengerState messenger,
    String message,
    String? actionLabel,
    VoidCallback? onAction,
    DateTime? until,
    DateTime Function() now,
  ) {
    final left = until?.difference(now());
    return messenger.showSnackBar(
      SnackBar(
        duration: left == null ? lingers : (left.isNegative ? Duration.zero : left),
        padding: const EdgeInsets.symmetric(horizontal: PostinoSpacing.s4, vertical: PostinoSpacing.s1),
        content: PostinoSnackbar(
          message: message,
          actionLabel: actionLabel,
          until: until,
          now: now,
          onAction: onAction == null
              ? null
              : () {
                  onAction();
                  messenger.hideCurrentSnackBar();
                },
        ),
      ),
    );
  }

  @override
  State<PostinoSnackbar> createState() => _PostinoSnackbarState();
}

class _PostinoSnackbarState() extends State<PostinoSnackbar> {
  late int _left = _seconds();
  Timer? _timer;

  int _seconds() {
    final ms = widget.until?.difference(widget.now()).inMilliseconds ?? 0;
    return ms <= 0 ? 0 : (ms / 1000).ceil();
  }

  @override
  void initState() {
    super.initState();
    if (widget.until == null) return;
    _timer = Timer.periodic(const Duration(seconds: 1), (t) {
      setState(() => _left = _seconds());
      if (_left <= 0) t.cancel();
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = context.pc;
    final countdown = widget.until == null ? null : '$_left s';
    return Semantics(
      container: true,
      liveRegion: true,
      label: countdown == null ? widget.message : '${widget.message}, $countdown',
      child: Row(
        spacing: PostinoSpacing.s3,
        children: [
          Expanded(
            // The texts are in the container's label: only the button adds a node.
            child: ExcludeSemantics(
              child: PostinoSelectable(
                child: Row(
                  spacing: PostinoSpacing.s3,
                  children: [
                    Flexible(
                      child: Text(widget.message, style: PostinoText.label.copyWith(color: c.snackbarFg)),
                    ),
                    if (countdown != null) Text(countdown, style: PostinoText.metaStrong.copyWith(color: c.snackbarFg)),
                  ],
                ),
              ),
            ),
          ),
          // The design's snackbar action: a ghost button in snackbar-action (as the Banner restyles its ghost).
          if ((widget.actionLabel, widget.onAction) case (final label?, final onAction?))
            TextButtonTheme(
              data: TextButtonThemeData(style: TextButton.styleFrom(foregroundColor: c.snackbarAction)),
              child: PostinoButton(
                label: label,
                onPressed: onAction,
                variant: PostinoButtonVariant.ghost,
                size: PostinoButtonSize.sm,
              ),
            )
          else
            // As high as with the button.
            const SizedBox(height: PostinoSize.touchTargetAndroid),
        ],
      ),
    );
  }
}
