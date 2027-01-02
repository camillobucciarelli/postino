import 'dart:async';

import 'package:flutter/widgets.dart';

import '../../../i18n/strings.g.dart';
import 'composer_handle.dart';

/// A composition written in a panel (desktop, #425): it plugs itself in the panel's [handle], which asks it for the
/// focus and, before another message takes its place, what becomes of the Bozza. Without a [handle] it does nothing.
mixin ComposerInPanel<T extends StatefulWidget> on State<T> {
  /// The panel it is written in; null: a page.
  ComposerHandle? get handle;

  /// The Account the Bozza leaves from.
  String get sender;

  /// Whether the form is there to write in.
  bool get ready;

  /// The A and the editor: writing starts in the first one still empty.
  TextEditingController get to;
  FocusNode get editorFocus;

  /// The engine is preparing the message.
  bool get sending;

  /// The files picked being copied into the Bozza.
  Future<void> get copying;

  /// A Bozza was saved and its Account is still there. Without the Account it was removed too.
  bool get hasDraft;

  /// The last save; false: nothing is kept (the Account was removed).
  Future<bool> get lastSave;

  /// Saves the Bozza as it stands.
  Future<void> save();

  /// Shows [message] in the composer.
  void showError(String message);

  /// Plugs the composer in the panel; [subject] goes on its bar.
  void plugIn(TextEditingController subject) {
    final handle = this.handle;
    if (handle == null) return;
    handle
      ..settle = _settle
      ..focus = _focusStart
      ..sender = (() => sender)
      ..tellUnsaved = () => showError(context.t.composizione.draftNotSaved);
    subject.addListener(() => handle.subject.value = subject.text);
  }

  /// A Bozza taken up again is open: the focus goes where writing goes on, once the form is built in this frame. Not if
  /// it went elsewhere, or to a control of the panel, meanwhile.
  void focusReopened() {
    if (handle == null) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && FocusScope.of(context).hasPrimaryFocus) _focusStart();
    });
  }

  /// A, if it is empty (a forward), takes it by itself as it is built.
  void _focusStart() {
    if (ready && to.text.trim().isNotEmpty) editorFocus.requestFocus();
  }

  /// What becomes of the Bozza if another message takes its place now. Waits for the files being copied and for the last
  /// save; one that failed is tried once more.
  Future<DraftLeft> _settle() async {
    if (sending) return DraftLeft.sending;
    // A copy that broke off is not a Bozza that cannot be saved: the last save tells.
    await copying.onError<Object>((_, _) {});
    if (!mounted || !hasDraft) return DraftLeft.nothing;
    try {
      if (!await _saved()) return DraftLeft.nothing;
    } on Object {
      if (!mounted) return DraftLeft.failed;
      try {
        await save();
        if (!await _saved()) return DraftLeft.nothing;
      } on Object {
        return DraftLeft.failed;
      }
    }
    return sending ? DraftLeft.sending : DraftLeft.kept;
  }

  /// The end of [lastSave], those started meanwhile included.
  Future<bool> _saved() async {
    while (true) {
      final last = lastSave;
      final kept = await last;
      if (identical(last, lastSave)) return kept;
    }
  }
}
