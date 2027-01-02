import 'package:flutter/foundation.dart';

/// What becomes of a Bozza when another message takes its place (desktop, #425).
enum DraftLeft() {
  /// Nothing was written, or the Bozza could not be opened: there is nothing to say.
  nothing,

  /// Its last version is saved in the Bozze.
  kept,

  /// It is being sent: the send goes on.
  sending,

  /// Its last version could not be saved: closing it would lose it.
  failed,
}

/// The link between a composer and who may open another message in its place (desktop, #425), in the panel or over the
/// Sessione di smistamento: the composer plugs itself in while it is there, and the caller sets [onProblem] and
/// [onSendFailed].
class ComposerHandle() {
  /// The Oggetto as written, for the bar of the reduced panel.
  final subject = ValueNotifier<String>('');

  /// Waits for the last save, and says what would become of the Bozza if the composer closed now.
  Future<DraftLeft> Function()? settle;

  /// Puts the focus where the writing starts.
  VoidCallback? focus;

  /// The Account the Bozza leaves from, which the user may have changed.
  String Function()? sender;

  /// Shows in the composer that its last version is not saved.
  VoidCallback? tellUnsaved;

  /// The composer shows an error (a send refused, a file left out): it must be on screen.
  VoidCallback? onProblem;

  /// The send failed once the composer was gone, from this Account.
  void Function(String accountId)? onSendFailed;

  /// The composer is gone.
  void detach() => settle = focus = sender = tellUnsaved = null;
}
