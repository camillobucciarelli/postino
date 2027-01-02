import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:get_it/get_it.dart';
import 'package:routefly/routefly.dart';

import '../../core/domain/app_menu.dart';
import '../../core/domain/message.dart' show draftLabelId, sentLabelId;
import '../../core/domain/send_failures.dart';
import '../../core/domain/settings_repository.dart';
import '../../core/presentation/model_ready_notifier.dart';
import '../../design_system/design_system.dart';
import '../../features/account/presentation/onboarding_gate.dart';
import '../../features/impostazioni/presentation/onboarding_space.dart';
import '../../features/posta/presentation/posta_shortcuts.dart';
import '../../features/posta/presentation/refresh_mail.dart';
import '../../features/segnalazione/presentation/crash_report_prompt.dart';
import '../../i18n/strings.g.dart';
import '../../main.dart' show routePaths;
import '../report_problem.dart';
import 'composer_panel.dart';
import 'draft_over.dart' show showQueued;
import 'posta_routes.dart';
import 'posta_views.dart';

/// Layout of `/posta`: draws the view of the current URI itself (unified, Account, Etichetta, Conversazione),
/// so the outgoing view can fade out with its own params. The child route pages just delegate here.
/// A Conversazione, or the composer of a Bozza, opens beside (from 900) or over its list, which stays mounted: the list it was opened from.
class PostaLayout extends StatefulWidget {
  // ignore: use_primary_constructors, routefly legge il nome del widget dal testo della classe
  const PostaLayout({super.key});

  @override
  State<PostaLayout> createState() => _PostaLayoutState();
}

class _PostaLayoutState() extends State<PostaLayout> {
  /// The last list shown: a Conversazione stays beside it. Null before any (a deep link).
  String? _list;

  /// The Account of the list shown (null: the Posta unificata): what `/` searches in.
  String? _accountId;

  /// The Etichetta of the list shown, null for the Posta unificata and an Account's inbox.
  String? _labelId;

  /// The Conversazione Invia of its reply went back to: it takes the focus once open, also beside the list (#422).
  (String, String)? _focusOnOpen;

  /// The Bozza of the route on its way to the panel.
  (String, String)? _toPanel;

  /// What the keyboard shortcuts move: the list in front plugs itself in.
  final _cursor = ListCursor();

  late final StreamSubscription<void> _menu;

  /// The sends that failed for good while the app is in front (#422).
  late final StreamSubscription<SendFailure> _failures;

  /// The sidebar choice and the list width saved by an earlier run (null: none); the layout waits for it, so the bar does not jump.
  late final Future<(bool?, double?)> _saved = () async {
    final settings = GetIt.I<SettingsRepository>();
    final expanded = await settings.sidebarExpanded();
    return (expanded, _width = await settings.listWidth());
  }();

  /// The current preferred list width: the list is recreated on every Account/Etichetta, so it must outlive it.
  double? _width;

  @override
  void initState() {
    super.initState();
    _cursor.reportProblem = reportProblem;
    // The Account of the list in front, read when the key is pressed.
    _cursor.search = () => openSearch(accountId: _accountId, labelId: _labelId);
    _cursor.refresh = () => unawaited(refreshMail(context));
    // The «Aggiorna» of the macOS menu (#251), the same as the bar's.
    _menu = GetIt.I<AppMenu>().refresh.listen((_) {
      if (mounted) unawaited(refreshMail(context));
    });
    // Riprova reopens the failed message as a Bozza, as its row in Inviati does, back to its Conversazione after
    // Invia. Queued behind the Snackbar on screen: the Annulla of another send stays until its window ends.
    _failures = GetIt.I<SendFailures>().failed.listen((f) {
      if (!mounted) return;
      PostinoSnackbar.queue(
        context,
        message: context.t.inviati.failed,
        actionLabel: context.t.inviati.retry,
        onAction: () => unawaited(
          reopenAsDraft(f.accountId, f.messageId, open: (a, id) => openDraft(a, id, from: f.conversationId)),
        ),
      );
    });
  }

  @override
  void dispose() {
    unawaited(_failures.cancel());
    unawaited(_menu.cancel());
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // Routefly.of subscribes to route changes; the last configuration is the active route.
    final own = Routefly.of(context).route.uri.path;
    final uri = Routefly.currentUri;
    // Built from the URI, not from Routefly.query, so the outgoing view keeps its own params while it fades out.
    final PostaRoute(:list, :open, :draft, :from, :detail, :accountId, :labelId) = PostaRoute.parse(
      uri,
      isLayout: Routefly.currentOriginalPath == own,
      last: _list,
    );
    if (detail == null) _list = list;
    final focusDetail = open != null && open == _focusOnOpen;
    if (focusDetail) _focusOnOpen = null;
    _accountId = accountId;
    _labelId = labelId;
    // A link to a Bozza on desktop: it opens in the panel, over its list.
    final inPanel = draft != null && GetIt.I<ComposerPanel>().hosted;
    if (inPanel && draft != _toPanel) {
      _toPanel = draft;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _toPanel = null;
        openDraft(draft.$1, draft.$2, from: from);
        unawaited(Routefly.navigate(list));
      });
    }
    void back() => Routefly.navigate(list);
    // A Conversazione fading out may close late (#378): not the one opened since.
    void backFrom((String, String) conversation) {
      if (PostaRoute.parse(Routefly.currentUri, isLayout: false).open == conversation) back();
    }

    // Invia: the composer closes and the Snackbar of Annulla invio shows under this layout's messenger (the
    // app's: PostaLayout outlives the composer in both layouts), so it survives the detail going away.
    void queued(String accountId, String messageId, DateTime until) {
      // The preparation may outlast the composer: go back only if the route is still this very composer. By
      // Message-ID alone: the route keeps the originating Account, which is not the sender picked in the composer.
      final now = Routefly.currentUri.pathSegments;
      if (now.length > 3 && now[2] == 'bozza' && now[3] == messageId) {
        // A reply goes back to the Conversazione it answered, with the focus; a new message to the list.
        if (from == null) {
          back();
        } else {
          _focusOnOpen = (now[1], from);
          openConversation(now[1], from);
        }
      }
      showQueued(
        context,
        until,
        onUndo: () => reopenAsDraft(accountId, messageId, open: (a, id) => openDraft(a, id, from: from)),
      );
    }

    // One shell above the content: only the content is replaced on navigation.
    // Above the gate: the keys work during the onboarding too (p shares the log without an Account).
    return PostaShortcuts(
      cursor: _cursor,
      child: CrashReportPrompt(
        onReport: reportProblem,
        child: OnboardingGate(
          onReportProblem: reportProblem,
          spaceStep: (space, onBack) => OnboardingSpace(space: space, onBack: onBack),
          child: ModelReadyNotifier(
            child: FutureBuilder<(bool?, double?)>(
              future: _saved,
              builder: (context, saved) => saved.connectionState != ConnectionState.done
                  ? const SizedBox.shrink()
                  : PostinoSidebarShell(
                      drawer: postaDrawer(accountId: accountId, labelId: labelId),
                      closeLabel: context.t.sidebar.close,
                      openLabel: context.t.sidebar.open,
                      expanded: saved.data!.$1,
                      onExpandedChanged: (expanded) =>
                          GetIt.I<SettingsRepository>().setSidebarExpanded(expanded: expanded),
                      child: PostinoSnackbarHost(
                        // Outside the fade: while the outgoing list's layout is still shown, the incoming list
                        // already keeps the system's Indietro in the app (#365).
                        child: PopScope(
                          canPop: list == routePaths.posta.path,
                          child: PostinoFadeThrough(
                            transitionKey: list,
                            child: PostinoListDetailLayout(
                              listWidth: _width,
                              onListWidthChanged: (w) {
                                _width = w;
                                unawaited(GetIt.I<SettingsRepository>().setListWidth(w));
                              },
                              resizeLabel: context.t.listWidth.label,
                              resizeValueLabel: (w) => context.t.listWidth.value(px: w.round()),
                              resizeResetLabel: context.t.listWidth.reset,
                              list: switch ((accountId, labelId)) {
                                (final a?, draftLabelId) => postaDraftsView(
                                  a,
                                  selected: inPanel ? null : detail,
                                  cursor: _cursor,
                                ),
                                (final a?, sentLabelId) => postaSentView(a, selected: open, cursor: _cursor),
                                (final a?, final l?) => postaLabelView(a, l, selected: open, cursor: _cursor),
                                (final a?, null) => postaAccountView(a, selected: open, cursor: _cursor),
                                _ => postaUnifiedView(selected: open, cursor: _cursor),
                              },
                              detail: inPanel
                                  ? null
                                  : draft != null
                                  ? postaComposerView(draft.$1, draft.$2, onClose: back, onQueued: queued, from: from)
                                  : open == null
                                  ? null
                                  : postaConversationView(
                                      open.$1,
                                      open.$2,
                                      onBack: () => backFrom(open),
                                      cursor: _cursor,
                                      onOpenDraft: (id) => openDraft(open.$1, id, from: open.$2),
                                      view: labelId,
                                    ),
                              detailKey: inPanel ? null : detail,
                              focusDetail: focusDetail,
                              empty: Builder(
                                builder: (context) => PostinoEmptyState(
                                  title: context.t.conversazione.selectTitle,
                                  body: context.t.conversazione.selectBody,
                                  icon: PostinoIcons.inbox,
                                ),
                              ),
                              onClose: back,
                              // The system's Indietro from another list goes to the Posta unificata (#210, an
                              // Account's inbox opened from its summary); from it, it leaves the app (#365).
                              onListBack: list == routePaths.posta.path
                                  ? null
                                  : () => unawaited(Routefly.navigate(routePaths.posta.path)),
                            ),
                          ),
                        ),
                      ),
                    ),
            ),
          ),
        ),
      ),
    );
  }
}
