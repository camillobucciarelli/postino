import 'dart:async';

import 'package:flutter/semantics.dart';
import 'package:flutter/widgets.dart';
import 'package:get_it/get_it.dart';

import '../../design_system/design_system.dart';
import '../../features/composizione/presentation/composer_view.dart';
import '../../i18n/strings.g.dart';
import 'composer_panel.dart';
import 'draft_over.dart' show showQueued;
import 'focus_behind_panel.dart';
import 'posta_views.dart';

/// Draws the [ComposerPanel] over the app's pages ([child], with their own Navigator), on desktop: it is above them, so
/// the Bozza stays open whatever page comes. The Navigator it adds is the root one: the dialogs and the popovers, of
/// the pages and of the composer, open there and cover both.
class const ComposerPanelHost({super.key, required final Widget child}) extends StatefulWidget {
  @override
  State<ComposerPanelHost> createState() => _ComposerPanelHostState();
}

class _ComposerPanelHostState() extends State<ComposerPanelHost> {
  final _panel = GetIt.I<ComposerPanel>();
  final _focus = FocusScopeNode(debugLabel: 'Composizione');
  final _pages = FocusNode(debugLabel: 'Pagine', canRequestFocus: false, skipTraversal: true);
  final _restore = FocusNode(debugLabel: 'Ripristina');

  /// What the panel showed before the last change, to tell what changed.
  PanelDraft? _draft;
  PostinoPanelSize _size = PostinoPanelSize.normal;
  int _focusRequests = 0;

  /// What had the focus when the panel opened, and the last thing that had it in the message: Riduci and Ripristina
  /// come back to it.
  FocusNode? _before;
  FocusNode? _writing;

  @override
  void initState() {
    super.initState();
    _panel
      ..hosted = true
      ..hidesPages = (() => PostinoPanelGeometry.hidesPages(MediaQuery.sizeOf(context), _panel.size))
      ..onReplaced = _onReplaced
      ..onSendFailed = ((draft, accountId) => _offer(context.t.inviati.failed, draft, accountId))
      ..addListener(_onPanel);
    FocusManager.instance.addListener(_onFocus);
  }

  @override
  void dispose() {
    FocusManager.instance.removeListener(_onFocus);
    _panel
      ..hosted = false
      ..hidesPages = null
      ..onReplaced = null
      ..onSendFailed = null
      ..removeListener(_onPanel);
    _focus.dispose();
    _pages.dispose();
    _restore.dispose();
    super.dispose();
  }

  void _onFocus() {
    final node = FocusManager.instance.primaryFocus;
    if (node?.context?.findAncestorWidgetOfExactType<PostinoComposerLayout>() != null && _focus.hasFocus) {
      _writing = node;
    }
  }

  void _onPanel() {
    final old = _draft;
    final draft = _panel.draft;
    final size = _panel.size;
    final t = context.t.composizione.panel;
    if (draft == null && old != null) {
      // Not from someone reading elsewhere: the focus goes back only from the panel.
      if (_focus.hasFocus) _leave(old);
    } else if (draft == old && size != _size) {
      _announce(switch (size) {
        PostinoPanelSize.reduced => t.reduced,
        PostinoPanelSize.enlarged => t.enlarged,
        PostinoPanelSize.normal => t.restored,
      });
    }
    if (draft != old) _writing = null;
    if (draft != null && old == null && !_focus.hasFocus) _before = FocusManager.instance.primaryFocus;
    if (draft != null && _panel.focusRequests != _focusRequests) {
      _enter();
    } else if (draft != null && size == PostinoPanelSize.reduced && _focus.hasFocus) {
      // Reduced for a page, not by the user: the keys are that page's.
      _yieldFocus();
    }
    _focusRequests = _panel.focusRequests;
    setState(() {
      _draft = draft;
      _size = size;
    });
  }

  /// The focus goes in the panel, where it was; on its bar, to Ripristina.
  void _enter() => WidgetsBinding.instance.addPostFrameCallback((_) {
    final draft = _panel.draft;
    if (!mounted || draft == null) return;
    if (_panel.size == PostinoPanelSize.reduced) return _restore.requestFocus();
    final writing = _writing;
    if (writing?.context?.mounted ?? false) return writing!.requestFocus();
    _focus.requestFocus();
    draft.handle.focus?.call();
  });

  void _leave(PanelDraft closed) => WidgetsBinding.instance.addPostFrameCallback((_) {
    // Another message may have taken its place at once.
    if (!mounted || _panel.draft != null) return;
    final from = closed.from;
    focusBehindPanel(_pages, conversation: from == null ? null : (closed.accountId, from), before: _before);
  });

  /// The focus goes from the panel to the page in front, unless that took it by itself as it opened.
  void _yieldFocus() => WidgetsBinding.instance.addPostFrameCallback((_) {
    if (mounted && _focus.hasFocus) focusBehindPanel(_pages, before: _before);
  });

  void _announce(String message) =>
      unawaited(SemanticsService.sendAnnouncement(View.of(context), message, Directionality.of(context)));

  void _onReplaced(PanelDraft draft, String accountId, {required bool canReopen}) {
    final saved = context.t.composizione.draftSaved;
    canReopen ? _offer(saved, draft, accountId) : PostinoSnackbar.queue(context, message: saved);
  }

  /// Riapri, for a Bozza that left the panel without the user closing it. Queued: an Annulla on screen stays.
  void _offer(String message, PanelDraft draft, String accountId) {
    if (!mounted) return;
    PostinoSnackbar.queue(
      context,
      message: message,
      actionLabel: context.t.composizione.reopen,
      onAction: () => unawaited(_panel.open(accountId, draft.messageId, from: draft.from)),
    );
  }

  void _onQueued(PanelDraft draft, String accountId, String messageId, DateTime until) {
    _panel.sent(draft);
    if (!mounted) return;
    showQueued(
      context,
      until,
      onUndo: () => unawaited(
        reopenAsDraft(accountId, messageId, open: (a, id) => unawaited(_panel.open(a, id, from: draft.from))),
      ),
    );
  }

  @override
  Widget build(BuildContext context) => _Pages(
    draft: _draft,
    size: _size,
    // The heroes of the app stay those between its pages.
    child: HeroControllerScope.none(
      child: Navigator(
        onGenerateRoute: (settings) => _AppRoute(
          settings: settings,
          pageBuilder: (context, _, _) => Builder(builder: _layout),
        ),
      ),
    ),
  );

  Widget _layout(BuildContext context) {
    // Rebuilt with this host, though the route is built once.
    context.dependOnInheritedWidgetOfExactType<_Pages>();
    final draft = _draft;
    return PostinoPanelLayout(
      label: context.t.composizione.panel.label,
      focusNode: _focus,
      size: _size,
      onClose: _panel.close,
      panel: draft == null ? null : _composer(draft),
      bar: draft == null ? null : _bar(draft),
      pagesFocusNode: _pages,
      child: widget.child,
    );
  }

  Widget _composer(PanelDraft draft) {
    final t = context.t.composizione.panel;
    final enlarged = _size == PostinoPanelSize.enlarged;
    // Below 900 it fills the window already.
    final fills = PostinoPanelGeometry.fillsWindow(MediaQuery.sizeOf(context));
    return ComposerView(
      key: ObjectKey(draft),
      accountId: draft.accountId,
      messageId: draft.messageId,
      origin: draft.from,
      handle: draft.handle,
      inPanel: true,
      onClose: _panel.close,
      onQueued: (accountId, messageId, until) => _onQueued(draft, accountId, messageId, until),
      panelActions: [
        PostinoIconButton(icon: PostinoIcons.reduce, label: t.reduce, onPressed: _panel.reduce),
        if (!fills)
          PostinoIconButton(
            icon: enlarged ? PostinoIcons.shrink : PostinoIcons.enlarge,
            label: enlarged ? t.restore : t.enlarge,
            onPressed: enlarged ? _panel.shrink : _panel.enlarge,
          ),
      ],
    );
  }

  Widget _bar(PanelDraft draft) {
    final t = context.t.composizione;
    return ValueListenableBuilder(
      valueListenable: draft.handle.subject,
      builder: (context, subject, _) => PostinoPanelBar(
        title: subject.trim().isEmpty ? t.title : subject,
        onTap: _panel.shrink,
        actions: [
          PostinoIconButton(
            icon: PostinoIcons.chevronUp,
            label: t.panel.restore,
            focusNode: _restore,
            onPressed: _panel.shrink,
          ),
          PostinoIconButton(icon: PostinoIcons.enlarge, label: t.panel.enlarge, onPressed: _panel.enlarge),
          PostinoIconButton(icon: PostinoIcons.close, label: t.close, onPressed: _panel.close),
        ],
      ),
    );
  }
}

/// The pages and the panel: never popped. A dialog that closes twice would take the whole app away with it.
class _AppRoute({required super.settings, required super.pageBuilder}) extends PageRouteBuilder<void> {
  // super completes the pop: here there is none.
  @override
  // ignore: must_call_super
  bool didPop(void result) => false;
}

/// Carries a rebuild of the host across its Navigator, which builds the page once.
class const _Pages({required final PanelDraft? draft, required final PostinoPanelSize size, required super.child})
    extends InheritedWidget {
  @override
  bool updateShouldNotify(_Pages old) => true;
}
