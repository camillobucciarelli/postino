import 'dart:async';

import 'package:flutter/widgets.dart';

import '../../../design_system/design_system.dart';
import '../../../i18n/strings.g.dart';
import '../domain/triage_session.dart';
import 'triage_over.dart';

/// Annulla of the Sessione di smistamento: the last step, card by card to the first.
mixin TriageUndo on TriageOver {
  /// Null until the first list comes; then its cards stay.
  TriageSession? get session;

  /// The card of the step taken back is in front again.
  void undone();

  /// Closes the «Riprova» on screen, if any.
  VoidCallback? _closeRetry;

  void undo() => unawaited(_undo());

  @override
  void dispose() {
    // It would retry on a Sessione no longer there; not now, with the tree locked.
    WidgetsBinding.instance.addPostFrameCallback((_) => _closeRetry?.call());
    super.dispose();
  }

  /// The card comes back once its messages are as they were: an Azione meanwhile would cross with the Annulla.
  Future<void> _undo() async {
    final session = this.session;
    if (busy || session == null || !session.canUndo) return;
    setState(() => busy = true);
    var back = false;
    try {
      back = await session.back();
    } finally {
      if (mounted) setState(() => busy = false);
    }
    if (mounted) back ? undone() : _failed(session);
  }

  void _failed(TriageSession session) {
    final t = context.t.smistamento;
    final done = session.done;
    final shown = PostinoSnackbar.show(
      context,
      message: t.undoFailed,
      actionLabel: t.undoRetry,
      // Not another card's, gone past since.
      onAction: () => session.done == done ? undo() : null,
    );
    final close = _closeRetry = shown.close;
    unawaited(
      shown.closed.then((_) {
        if (_closeRetry == close) _closeRetry = null;
      }),
    );
  }
}
