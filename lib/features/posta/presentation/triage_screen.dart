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
import '../domain/reply_draft_use_case.dart';
import '../domain/reply_kind.dart';
import '../domain/triage_passed.dart';
import '../domain/triage_session.dart';
import 'conversation_actions.dart';
import 'conversation_labels.dart';
import 'posta_shortcuts.dart';
import 'swipe_view.dart';
import 'triage_act.dart';
import 'triage_conversation_card.dart';
import 'triage_end.dart';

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
}) extends StatefulWidget {
  @override
  State<TriageScreen> createState() => _TriageScreenState();
}

class _TriageScreenState() extends State<TriageScreen> {
  final _inbox = GetIt.I<InboxRepository>();
  final _passed = GetIt.I<TriagePassed>();
  final _clock = GetIt.I<Clock>();
  late final _entries = streamSignal(() {
    final id = widget.accountId;
    return id == null ? _inbox.watchUnifiedInbox() : _inbox.watchMessages(id, inboxLabelId);
  });
  late final _swipes = streamSignal(() => GetIt.I<SwipeActionsRepository>().watch());
  late final _cursor = ListCursor()
    ..move = _move
    ..act = _onLetter
    ..reply = _reply
    ..labels = _label
    ..undo = _undo;
  final _card = FocusNode(debugLabel: 'scheda');
  final _cardKey = GlobalKey();

  /// Null until the first list comes; then its cards stay.
  TriageSession? _session;
  Duration? _elapsed;
  PostinoTriageDirection? _armed;

  /// The attachments known here of the card with this message.
  ({String messageId, List<Attachment> attachments})? _details;

  /// The picker, the composer or the Conversazione is opening or open: no Azione meanwhile.
  bool _busy = false;

  @override
  void dispose() {
    // To the end: the next Sessione starts over from what is still da leggere.
    if (_session case final s? when s.current == null) _passed.clear();
    _entries.dispose();
    _swipes.dispose();
    _card.dispose();
    super.dispose();
  }

  /// The view's row of [e]'s Conversazione now; null once it left.
  InboxEntry? _live(InboxEntry e) => _entries.value.value?.where((l) => keyOf(l) == keyOf(e)).firstOrNull;

  bool _still(InboxEntry e) => _live(e)?.unread ?? false;

  /// The card in front, as it is now.
  InboxEntry? get _current => switch (_session?.current) {
    final e? => _live(e) ?? e,
    null => null,
  };

  void _pass(TriageOutcome outcome, Future<void> Function() undo) {
    final session = _session!;
    final entry = session.current!;
    if (outcome.staysUnread) _passed.add(entry);
    setState(() {
      _armed = null;
      session.pass(
        outcome,
        undo: () {
          _passed.remove(entry);
          return undo();
        },
        still: _still,
      );
    });
    _arrived(triageOutcomeSpoken(context.t.smistamento, outcome));
  }

  /// Another card is in front, or the end: says so, after [what] was done.
  void _arrived(String what) {
    final t = context.t.smistamento;
    final session = _session!;
    final entry = _current;
    if (entry == null) _elapsed ??= _clock.now().difference(session.startedAt);
    final next = entry == null ? t.done : t.card(progress: _progress(session), card: triageCardLabel(context, entry));
    unawaited(SemanticsService.sendAnnouncement(View.of(context), '$what. $next', Directionality.of(context)));
    // A button of the summary may have had it.
    if (entry != null) _card.requestFocus();
  }

  String _progress(TriageSession s) => context.t.smistamento.progress(n: s.number, total: s.cards.length);

  void _run(MailAction action) {
    final entry = _current;
    if (entry == null || _busy) return;
    final act = TriageAct(entry.account.id, entry.message.conversationId, action);
    final applied = act.apply();
    _pass(
      switch (action) {
        Archive() => TriageOutcome.archived,
        Delete() => TriageOutcome.deleted,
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

  /// The Azione of [direction]; true when the card goes at once (not for Applica Etichetta, which opens the picker).
  bool _go(PostinoTriageDirection direction) {
    final entry = _current;
    if (entry == null || _busy) return false;
    final action = _view(_choice(direction), entry).action;
    if (action == null) {
      _label();
      return false;
    }
    _run(action);
    return true;
  }

  void _onLetter(PostaAction letter) {
    final entry = _current;
    if (entry == null) return;
    final action = mailActionFor(letter, starred: isStarred(entry), view: inboxLabelId);
    if (action != null && action is! MarkUnread) _run(action);
  }

  void _move(int delta) {
    if (delta > 0) _skip();
  }

  void _skip() {
    if (_current != null && !_busy) _pass(TriageOutcome.skipped, () async {});
  }

  void _undo() {
    if (_busy) return;
    final undo = _session?.back();
    if (undo == null) return;
    unawaited(undo());
    setState(() => _elapsed = null);
    _arrived(context.t.smistamento.undone);
  }

  /// [open]s something over the card in front; no other starts meanwhile.
  Future<void> _over(Future<void> Function(InboxEntry entry) open) async {
    final entry = _current;
    if (entry == null || _busy) return;
    setState(() => _busy = true);
    try {
      await open(entry);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  /// Applica Etichetta: the picker over the card; closed with a change, on to the next one.
  void _label() => unawaited(
    _over((entry) async {
      final (a, c) = keyOf(entry);
      final before = await messagesOf(a, c, view: inboxLabelId);
      final anchor = _cardKey.currentContext;
      if (!mounted || anchor == null || !anchor.mounted) return;
      await openLabelPicker(
        anchor,
        accountId: a,
        conversationId: c,
        labelsAreFolders: entry.account.provider.labelsAreFolders,
        returnFocus: _card,
        view: inboxLabelId,
        snackbarContext: context,
      );
      final after = await messagesOf(a, c);
      if (mounted && labelsChanged(before, after)) _pass(TriageOutcome.labelled, () => undoLabels(a, c, before));
    }),
  );

  /// Rispondi ora: a Bozza as from the open Conversazione, in the composer; after Invia the Conversazione is read, and
  /// on to the next one. Closed without sending, the card is still there.
  void _reply() => unawaited(
    _over((entry) async {
      final (a, c) = keyOf(entry);
      final drafts = GetIt.I<ReplyDraftUseCase>();
      final messages = await _inbox.watchConversation(a, c, view: inboxLabelId).first;
      if (messages.isEmpty) return;
      final source = await drafts.source(a, c, messages, ReplyKind.reply, self: entry.account.address);
      if (!mounted) return;
      final id = await drafts.save(entry.account, source);
      if (id == null || !mounted || !await widget.onOpenDraft(a, id, from: c) || !mounted) return;
      final read = TriageAct(a, c, const MarkRead());
      final applied = read.apply();
      _pass(TriageOutcome.replied, () => applied.then((_) => read.undo()));
    }),
  );

  /// «Leggi tutto»: back from it the card is the same, or the next one when the Conversazione left the posta in arrivo.
  void _open() => unawaited(
    _over((entry) async {
      final (a, c) = keyOf(entry);
      await widget.onOpenConversation(a, c);
      if (!mounted || (await messagesOf(a, c)).any((m) => m.labelIds.contains(inboxLabelId)) || !mounted) return;
      setState(() => _session!.stepOver(still: _still));
      _arrived(context.t.smistamento.next);
    }),
  );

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
        for (final (key, d) in const [
          (LogicalKeyboardKey.arrowLeft, PostinoTriageDirection.left),
          (LogicalKeyboardKey.arrowRight, PostinoTriageDirection.right),
          (LogicalKeyboardKey.arrowUp, PostinoTriageDirection.up),
          (LogicalKeyboardKey.arrowDown, PostinoTriageDirection.down),
        ])
          // One card per press: a key held down must not run through them.
          SingleActivator(key, includeRepeats: false): () => _go(d),
      },
      child: Focus(
        autofocus: true,
        child: Scaffold(
          body: SafeArea(child: SignalBuilder(builder: _content)),
        ),
      ),
    ),
  );

  Widget _content(BuildContext context) {
    final t = context.t.smistamento;
    final list = _entries.value.value;
    // Read here, so the card follows them.
    _swipes.value;
    if (list == null) return Center(child: PostinoSpinner(label: t.loading));
    final session = _session ??= TriageSession(
      TriageSession.deck(list, passed: _passed.contains),
      startedAt: _clock.now(),
    );
    final entry = _current;
    if (entry != null && _details?.messageId != entry.message.id) unawaited(_loadDetails(entry));
    final total = session.cards.length;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        PostinoTriageProgress(
          label: _progress(session),
          value: total == 0 ? 1 : session.done / total,
          progressLabel: t.progressBar,
          exitLabel: t.exit,
          onExit: widget.onExit,
          undoLabel: t.undo,
          onUndo: session.canUndo ? _undo : null,
        ),
        Expanded(
          child: entry == null
              ? triageEnd(context, session, elapsed: _elapsed ?? Duration.zero, onDone: widget.onExit)
              : _deck(context, session, entry),
        ),
      ],
    );
  }

  Widget _deck(BuildContext context, TriageSession session, InboxEntry entry) {
    final t = context.t.smistamento;
    final actions = {for (final d in PostinoTriageDirection.values) d: _view(_choice(d), entry).shown};
    return PostinoTriageLayout(
      card: PostinoTriageDeck(
        key: _cardKey,
        cardKey: keyOf(entry),
        focusNode: _card,
        behind: session.behind,
        semanticLabel: t.card(progress: _progress(session), card: triageCardLabel(context, entry)),
        actions: actions,
        onAct: _go,
        onOpen: _open,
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
        onReply: _reply,
      ),
    );
  }
}
