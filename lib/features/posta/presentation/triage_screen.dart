import 'dart:async';

// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart' show SemanticsService;
import 'package:flutter/services.dart';
import 'package:get_it/get_it.dart';
import 'package:signals_flutter/signals_flutter.dart';

import '../../../core/domain/inbox_repository.dart';
import '../../../core/domain/mail_action.dart';
import '../../../core/domain/message.dart';
import '../../../core/domain/platform_services.dart';
import '../../../core/domain/swipe_actions.dart';
import '../../../core/domain/swipe_actions_repository.dart';
import '../../../design_system/design_system.dart';
import '../../../i18n/strings.g.dart';
import '../domain/inbox_sections.dart';
import '../domain/triage_outcome.dart';
import '../domain/triage_passed.dart';
import '../domain/triage_rule.dart';
import '../domain/triage_session.dart';
import 'conversation_actions.dart';
import 'posta_shortcuts.dart';
import 'swipe_view.dart';
import 'triage_act.dart';
import 'triage_conversation_card.dart';
import 'triage_end.dart';
import 'triage_outcome_view.dart';
import 'triage_over.dart';
import 'triage_rule_sheet.dart';
import 'triage_rules.dart';
import 'triage_undo.dart';

/// The Sessione di smistamento (#442): what is da leggere of [accountId], or of the Posta unificata (null), one
/// Conversazione at a time as a card. The four swipes, the arrows and the buttons run the Azioni of the Impostazioni;
/// the letters of the Posta run theirs, `r` answers now, `j` skips, `z` takes the last one back, Enter reads it all.
/// Showing a card does not mark it read. Esc, «Esci» and Indietro leave ([onExit]).
class const TriageScreen({
  super.key,
  final String? accountId,
  required final VoidCallback onExit,

  /// Opens the whole Conversazione over the Sessione; completes when it is closed.
  required final Future<void> Function(String accountId, String conversationId) onOpenConversation,

  /// Opens the composer of a Bozza over the Sessione; completes when it is closed, true after Invia.
  required final Future<bool> Function(String accountId, String messageId, {String? from}) onOpenDraft,

  /// Opens the whole form of the Regola that the Sessione offers (#447).
  required final OpenRuleForm onOpenRuleForm,

  /// Segnala un problema (`p`), over the Sessione.
  required final VoidCallback onReportProblem,
}) extends StatefulWidget {
  @override
  State<TriageScreen> createState() => _TriageScreenState();
}

class _TriageScreenState() extends State<TriageScreen> with TriageOver, TriageUndo, TriageRules {
  final _inbox = GetIt.I<InboxRepository>();
  final _passed = GetIt.I<TriagePassed>();
  final _clock = GetIt.I<Clock>();
  late final _entries = streamSignal(() {
    final id = widget.accountId;
    return id == null ? _inbox.watchUnifiedInbox() : _inbox.watchMessages(id, inboxLabelId);
  });
  late final _swipes = streamSignal(() => GetIt.I<SwipeActionsRepository>().watch());
  late final _cursor = ListCursor()
    ..act = _onLetter
    ..reply = reply
    ..labels = openLabels
    ..undo = undo
    ..reportProblem = _report;
  @override
  final card = FocusNode(debugLabel: 'scheda');
  @override
  final cardKey = GlobalKey();

  /// The focus of the page, for its shortcuts when there is no card.
  final _page = FocusNode(debugLabel: 'smistamento', skipTraversal: true);

  /// Whether the focus waits for the page over this one to go.
  var _focusLater = false;

  TriageSession? _session;
  @override
  TriageSession? get session => _session;
  Duration? _elapsed;
  PostinoTriageDirection? _armed;

  /// The attachments known here of the card with this message.
  ({String messageId, List<Attachment> attachments})? _details;

  @override
  void dispose() {
    // To the end: the next Sessione starts over from what is still da leggere.
    if (_session case final s? when s.current == null) _passed.clear();
    _entries.dispose();
    _swipes.dispose();
    card.dispose();
    _page.dispose();
    super.dispose();
  }

  @override
  InboxEntry? live(InboxEntry e) => _entries.value.value?.where((l) => keyOf(l) == keyOf(e)).firstOrNull;

  @override
  bool still(InboxEntry e) => live(e)?.unread ?? false;

  @override
  void notePassed(InboxEntry card, {required bool passed}) => passed ? _passed.add(card) : _passed.remove(card);

  @override
  void focusFront() => _focus(current == null ? _page : card);

  /// Gives [node] the focus; under another page, which keeps its own, only once that is gone.
  void _focus(FocusNode node) {
    _focusLater = !(ModalRoute.of(context)?.isCurrent ?? true);
    if (!_focusLater) node.requestFocus();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!(ModalRoute.isCurrentOf(context) ?? true) || !_focusLater) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && _focusLater) focusFront();
    });
  }

  @override
  InboxEntry? get current => switch (_session?.current) {
    final e? => live(e) ?? e,
    null => null,
  };

  @override
  void pass(TriageOutcome outcome, Future<bool> Function() undo, {Set<String> added = const {}}) {
    final session = _session!;
    final entry = session.current!;
    final shown = current!;
    if (outcome.staysUnread) _passed.add(entry);
    setState(() {
      _armed = null;
      session.pass(
        outcome,
        undo: () async {
          if (!await undo()) return false;
          _passed.remove(entry);
          return true;
        },
        still: still,
        rules: triageRules(shown, outcome, added: added),
      );
      propose(shown.account);
    });
    arrived(triageOutcomeView(context.t.smistamento, outcome).spoken);
  }

  @override
  void stepOver() {
    setState(() => _session!.stepOver(still: still));
    arrived(context.t.smistamento.next);
  }

  @override
  void arrived(String what) {
    final t = context.t.smistamento;
    final session = _session!;
    final entry = current;
    if (entry == null) _elapsed ??= _clock.now().difference(session.startedAt);
    final next = entry == null ? t.done : t.card(progress: _progress(session), card: triageCardLabel(context, entry));
    unawaited(SemanticsService.sendAnnouncement(View.of(context), '$what. $next', Directionality.of(context)));
    // A button of the summary may have had it.
    if (entry != null) _focus(card);
  }

  String _progress(TriageSession s) => context.t.smistamento.progress(n: s.number, total: s.cards.length);

  void _run(MailAction action) {
    final entry = current;
    if (entry == null || busy) return;
    final act = TriageAct(entry.account, entry.message.conversationId, action);
    final applied = act.apply();
    pass(
      switch (action) {
        Archive() => TriageOutcome.archived,
        Delete() => TriageOutcome.deleted,
        Snooze() => TriageOutcome.snoozed,
        Star() => TriageOutcome.starred,
        Unstar() => TriageOutcome.unstarred,
        _ => TriageOutcome.read,
      },
      // An Annulla quicker than the database would find nothing to take back.
      () => applied.then((_) => act.undo()),
    );
  }

  SwipeView _view(SwipeAction choice, InboxEntry entry) =>
      // Always «Segna come letto»: a card is da leggere, or was until «leggi tutto».
      swipeView(context, choice, starred: isStarred(entry), read: false, view: inboxLabelId);

  SwipeAction _choice(PostinoTriageDirection d) => (_swipes.value.value ?? swipeActionsDefault).of(switch (d) {
    PostinoTriageDirection.left => SwipeDirection.left,
    PostinoTriageDirection.right => SwipeDirection.right,
    PostinoTriageDirection.up => SwipeDirection.up,
    PostinoTriageDirection.down => SwipeDirection.down,
  });

  /// The Azione of [direction]; true when the card goes at once (not for the ones that open a picker, [_ask]).
  bool _go(PostinoTriageDirection direction) {
    final entry = current;
    if (entry == null || busy) return false;
    final choice = _choice(direction);
    final action = _view(choice, entry).action;
    if (action == null) {
      _ask(choice);
      return false;
    }
    _run(action);
    return true;
  }

  /// The picker [choice] needs before it acts.
  void _ask(SwipeAction choice) => choice == SwipeAction.snooze ? openSnooze() : openLabels();

  void _onLetter(PostaAction letter) {
    final entry = current;
    if (entry == null) return;
    if (letter == PostaAction.snooze) return openSnooze();
    final action = mailActionFor(letter, starred: isStarred(entry), view: inboxLabelId);
    if (action != null && action is! MarkUnread) _run(action);
  }

  /// `p`: not over what is opening or open (a reply being prepared), as the Azioni.
  void _report() {
    if (!busy) widget.onReportProblem();
  }

  void _skip() {
    if (current != null && !busy) pass(TriageOutcome.skipped, () async => true);
  }

  @override
  void undone() {
    setState(() {
      _elapsed = null;
      withdraw();
    });
    arrived(context.t.smistamento.undone);
  }

  Future<void> _loadDetails(InboxEntry entry) async {
    final (a, c) = keyOf(entry);
    final id = entry.message.id;
    _details = (messageId: id, attachments: const []);
    final messages = await _inbox.watchConversation(a, c, view: inboxLabelId).first;
    final found = messages.where((m) => m.message.id == id).firstOrNull?.body?.attachments ?? const <Attachment>[];
    if (mounted && found.isNotEmpty && _details?.messageId == id) {
      setState(() => _details = (messageId: id, attachments: found));
    }
  }

  @override
  Widget build(BuildContext context) => PostaShortcuts(
    cursor: _cursor,
    child: CallbackShortcuts(
      bindings: {
        const SingleActivator(LogicalKeyboardKey.escape): widget.onExit,
        // One card per press: a key held down must not run through them (in the lists `j` does).
        const SingleActivator(LogicalKeyboardKey.keyJ, includeRepeats: false): _skip,
        for (final (key, d) in const [
          (LogicalKeyboardKey.arrowLeft, PostinoTriageDirection.left),
          (LogicalKeyboardKey.arrowRight, PostinoTriageDirection.right),
          (LogicalKeyboardKey.arrowUp, PostinoTriageDirection.up),
          (LogicalKeyboardKey.arrowDown, PostinoTriageDirection.down),
        ])
          SingleActivator(key, includeRepeats: false): () => _go(d),
      },
      child: Focus(
        focusNode: _page,
        autofocus: true,
        child: Scaffold(
          body: SafeArea(child: SignalBuilder(builder: _content)),
        ),
      ),
    ),
  );

  TriageSession _start(List<InboxEntry> list) {
    // The page had the focus while the list was loading: Enter must open the first card too.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && !busy) card.requestFocus();
    });
    return TriageSession(TriageSession.deck(list, passed: _passed.contains), startedAt: _clock.now());
  }

  Widget _content(BuildContext context) {
    final t = context.t.smistamento;
    final list = _entries.value.value;
    // Read here, so the card follows them.
    _swipes.value;
    if (list == null) return Center(child: PostinoSpinner(label: t.loading));
    final session = _session ??= _start(list);
    final entry = current;
    if (entry != null && _details?.messageId != entry.message.id) unawaited(_loadDetails(entry));
    final total = session.cards.length;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        PostinoTriageProgress(
          label: withRules(session, _progress(session)),
          value: total == 0 ? 1 : session.done / total,
          progressLabel: t.progressBar,
          exitLabel: t.exit,
          onExit: widget.onExit,
          undoLabel: t.undo,
          onUndo: session.canUndo ? undo : null,
        ),
        if (entry == null)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: PostinoSpacing.s4),
            child: ruleBanner(context),
          ),
        Expanded(
          child: entry == null
              ? triageEnd(
                  context,
                  session,
                  elapsed: _elapsed ?? Duration.zero,
                  created: createdRules(session),
                  onDone: widget.onExit,
                )
              : _deck(context, session, entry),
        ),
      ],
    );
  }

  Widget _deck(BuildContext context, TriageSession session, InboxEntry entry) {
    final t = context.t.smistamento;
    final actions = {for (final d in PostinoTriageDirection.values) d: _view(_choice(d), entry).shown};
    final chosen = {for (final d in PostinoTriageDirection.values) _choice(d)};
    return PostinoTriageLayout(
      notice: ruleBanner(context),
      card: PostinoTriageDeck(
        key: cardKey,
        cardKey: keyOf(entry),
        focusNode: card,
        behind: session.behind,
        semanticLabel: t.card(progress: _progress(session), card: triageCardLabel(context, entry)),
        actions: actions,
        otherActions: {
          for (final c in SwipeAction.values)
            if (!chosen.contains(c))
              if (_view(c, entry) case (:final action, :final shown))
                shown.label: action == null ? () => _ask(c) : () => _run(action),
        },
        onAct: _go,
        onOpen: openWhole,
        onArmed: (d) => setState(() => _armed = d),
        builder: (toward, {required armed}) => triageConversationCard(
          context,
          entry,
          attachments: _details?.messageId == entry.message.id ? _details!.attachments : const [],
          stamp: actions[toward],
          armed: armed,
        ),
      ),
      commands: PostinoTriageActionBar(
        actions: actions,
        active: _armed,
        onAct: _go,
        skipLabel: t.skip,
        onSkip: _skip,
        replyLabel: t.reply,
        onReply: reply,
      ),
    );
  }
}
