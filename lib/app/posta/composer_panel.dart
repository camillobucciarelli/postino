import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:injectable/injectable.dart';

import '../../design_system/design_system.dart' show PostinoPanelSize;
import '../../features/composizione/presentation/composer_handle.dart';

/// The Bozza open in the panel: the Account and Message-ID it was opened with, and the Conversazione it was started
/// [from] (null for a new message).
class PanelDraft(final String accountId, final String messageId, {final String? from}) {
  /// The link to its composer.
  final handle = ComposerHandle();

  /// The Account it leaves from now.
  String get sender => handle.sender?.call() ?? accountId;

  /// Whether it is the Bozza [id] of [account]. The Message-ID alone is not enough: an IMAP message without one has an
  /// id that another Account may use too.
  bool matches(String account, String id) => messageId == id && (accountId == account || sender == account);
}

/// The panel of the compositore on desktop (#425, ADR 0027): which Bozza is open and how the panel shows it. One at a
/// time, and it outlives the pages. ComposerPanelHost draws it while it is there ([hosted]); without it (iOS and
/// Android) the composer is a page.
@lazySingleton
class ComposerPanel() extends ChangeNotifier {
  PanelDraft? _draft;
  PostinoPanelSize _size = PostinoPanelSize.normal;
  int _focusRequests = 0;
  Future<void> _last = Future.value();

  /// A host draws the panel.
  bool hosted = false;

  /// Whether the panel hides the pages now: the host, which draws it, knows the window.
  bool Function()? hidesPages;

  /// Closes the composer open as a page over the Sessione di smistamento; null for none. It is the other place a
  /// message is written in: one that opens in the panel closes it, and its Bozza is saved as by Chiudi.
  VoidCallback? closePage;

  /// Another message took the place of this one, which is saved in the Bozze: the host says so. With Riapri if
  /// [canReopen]: not when the other is over the Sessione di smistamento, or there would be two.
  void Function(PanelDraft draft, String accountId, {required bool canReopen})? onReplaced;

  /// The send of a Bozza no longer in the panel failed: the host says so, with Riapri.
  void Function(PanelDraft draft, String accountId)? onSendFailed;

  /// The Bozza open, null for none.
  PanelDraft? get draft => _draft;

  /// How the panel shows it.
  PostinoPanelSize get size => _size;

  /// Grows each time the panel must take the focus.
  int get focusRequests => _focusRequests;

  /// Opens a Bozza in the place of the one there, whose last version is saved first; the very same one just comes
  /// forward. When that cannot be saved it stays, saying why, and false: the other is not opened.
  Future<bool> open(String accountId, String messageId, {String? from}) => _inTurn(() async {
    if (_draft case final open? when open.matches(accountId, messageId)) {
      restore();
      return true;
    }
    if (!await _replace()) return false;
    closePage?.call();
    final draft = PanelDraft(accountId, messageId, from: from);
    draft.handle
      ..onProblem = (() => _onProblem(draft))
      ..onSendFailed = (sender) => onSendFailed?.call(draft, sender);
    _draft = draft;
    _size = PostinoPanelSize.normal;
    _focusRequests++;
    notifyListeners();
    return true;
  });

  /// Closes the Bozza there for another that opens elsewhere (over the Sessione di smistamento), as [open] does.
  Future<bool> makeRoom() => _inTurn(() => _replace(canReopen: false));

  /// One at a time: two messages started together would both find the same Bozza to replace.
  Future<bool> _inTurn(Future<bool> Function() step) {
    final done = _last.then((_) => step());
    _last = done.then((_) {}, onError: (_) {});
    return done;
  }

  Future<bool> _replace({bool canReopen = true}) async {
    final old = _draft;
    if (old == null) return true;
    final left = await old.handle.settle?.call() ?? DraftLeft.nothing;
    // Closed or sent meanwhile: whoever did it has said so.
    if (_draft != old) return true;
    if (left == DraftLeft.failed) {
      restore();
      old.handle.tellUnsaved?.call();
      return false;
    }
    final sender = old.sender;
    close();
    if (left == DraftLeft.kept) onReplaced?.call(old, sender, canReopen: canReopen);
    return true;
  }

  /// Closes the panel. The composer saves its Bozza as it goes.
  void close() {
    if (_draft == null) return;
    _draft = null;
    _size = PostinoPanelSize.normal;
    notifyListeners();
  }

  /// The Bozza was queued: its panel closes, if it is still this one. The Account is the one it was opened with.
  void sent(PanelDraft draft) {
    if (_draft == draft) close();
  }

  /// Riduci: only its bar is left.
  void reduce() => _resize(PostinoPanelSize.reduced);

  /// Ingrandisci.
  void enlarge() => _resize(PostinoPanelSize.enlarged);

  /// Ripristina, from its bar or from the whole window.
  void shrink() => _resize(PostinoPanelSize.normal);

  /// Brings the panel forward: out of its bar, or as it is.
  void restore() => _resize(_size == PostinoPanelSize.reduced ? PostinoPanelSize.normal : _size);

  /// To its bar, leaving the focus to the pages: the Sessione di smistamento opens, whose commands it would cover.
  void stepAside() {
    if (_draft == null || _size == PostinoPanelSize.reduced) return;
    _size = PostinoPanelSize.reduced;
    notifyListeners();
  }

  /// [stepAside] if it hides the pages: one opens from outside (a notification) and must be seen.
  void uncoverPages() {
    if (hidesPages?.call() ?? false) stepAside();
  }

  void _resize(PostinoPanelSize size) {
    if (_draft == null) return;
    _size = size;
    _focusRequests++;
    notifyListeners();
  }

  /// The composer shows an error: out of the bar, without taking the focus from the page.
  void _onProblem(PanelDraft draft) {
    if (_draft != draft || _size != PostinoPanelSize.reduced) return;
    _size = PostinoPanelSize.normal;
    notifyListeners();
  }
}
