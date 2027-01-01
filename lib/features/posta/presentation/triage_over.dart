import 'dart:async';

// ignore: deprecated_member_use
import 'package:flutter/material.dart' show ScaffoldMessenger;
import 'package:flutter/widgets.dart';
import 'package:get_it/get_it.dart';

import '../../../core/domain/inbox_repository.dart';
import '../../../core/domain/mail_action.dart';
import '../../../core/domain/message.dart';
import '../domain/conversation_label_intents.dart';
import '../domain/inbox_sections.dart';
import '../domain/reply_draft_use_case.dart';
import '../domain/reply_kind.dart';
import '../domain/triage_outcome.dart';
import 'conversation_labels.dart';
import 'snooze_picker.dart';
import 'triage_act.dart';
import 'triage_labels.dart';
import 'triage_messages.dart';
import 'triage_screen.dart';

/// What the Sessione di smistamento opens over the card in front, one at a time: the pickers of the Etichette
/// and of Posticipa, the composer, Segnala un problema and the whole Conversazione. Closed, the card is still there, or the next one when it is done with.
mixin TriageOver on State<TriageScreen> {
  /// Whether something is opening or open over the card: no Azione meanwhile.
  bool busy = false;

  /// The card in front, as it is now; null once they are over.
  InboxEntry? get current;

  /// The focus and the place of the card.
  FocusNode get card;
  GlobalKey get cardKey;

  /// The card in front is done with [outcome], which [undo] takes back: on to the next one. [added]: the Etichette it
  /// got.
  void pass(TriageOutcome outcome, Future<bool> Function() undo, {Set<String> added = const {}});

  /// On to the next card, the one in front gone from here with nothing to take back.
  void stepOver();

  Future<void> _over(Future<void> Function(InboxEntry entry) open) async {
    final entry = current;
    if (entry != null) await _alone(() => open(entry));
  }

  Future<void> _alone(Future<void> Function() open) async {
    if (busy) return;
    setState(() => busy = true);
    try {
      await open();
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  /// [pass] of what was done over the card: its own «Annulla» goes, the one of the Sessione takes it back.
  void _passOver(TriageOutcome outcome, Future<bool> Function() undo, {Set<String> added = const {}}) {
    ScaffoldMessenger.of(context).removeCurrentSnackBar();
    pass(outcome, undo, added: added);
  }

  /// Segnala un problema, from the log being read to its composer gone.
  void report() => unawaited(_alone(widget.onReportProblem));

  /// Applica Etichetta: the picker over the card; closed with a change, on to the next one.
  void openLabels() => unawaited(
    _over((entry) async {
      final (a, c) = keyOf(entry);
      final before = await messagesOf(a, c, view: inboxLabelId);
      GetIt.I<ConversationLabelIntents>().track((accountId: a, conversationId: c));
      final anchor = cardKey.currentContext;
      if (!mounted || anchor == null || !anchor.mounted) return;
      await openLabelPicker(
        anchor,
        accountId: a,
        conversationId: c,
        labelsAreFolders: entry.account.provider.labelsAreFolders,
        returnFocus: card,
        view: inboxLabelId,
        snackbarContext: context,
      );
      final after = await messagesOf(a, c);
      final (from, own) = (labelledFrom(a, c, before), await ownLabels(a));
      if (!mounted || !labelsChanged(from, after, own: own)) return;
      final added = labelsAdded(from, after, own: own);
      _passOver(TriageOutcome.labelled, () => undoLabels(entry.account, c, before), added: added);
    }),
  );

  /// Posticipa (#443): the picker over the card; with a momento chosen, on to the next one.
  void openSnooze() => unawaited(
    _over((entry) async {
      final anchor = cardKey.currentContext;
      if (anchor == null) return;
      final until = await pickSnoozeOf(anchor, entry.account.id, entry.message.conversationId, returnFocus: card);
      if (until == null || !mounted) return;
      final act = TriageAct(entry.account, entry.message.conversationId, Snooze(until));
      final applied = act.apply();
      pass(TriageOutcome.snoozed, () => applied.then((_) => act.undo()));
    }),
  );

  /// Rispondi ora: a Bozza as from the open Conversazione, in the composer; after Invia the Conversazione is read, and
  /// on to the next one. Closed without sending, the card is still there.
  void reply() => unawaited(
    _over((entry) async {
      final (a, c) = keyOf(entry);
      final drafts = GetIt.I<ReplyDraftUseCase>();
      final messages = await GetIt.I<InboxRepository>().watchConversation(a, c, view: inboxLabelId).first;
      if (messages.isEmpty) return;
      final source = await drafts.source(a, c, messages, ReplyKind.reply, self: entry.account.address);
      if (!mounted) return;
      final id = await drafts.save(entry.account, source);
      if (id == null || !mounted || !await widget.onOpenDraft(a, id, from: c) || !mounted) return;
      final read = TriageAct(entry.account, c, const MarkRead());
      final applied = read.apply();
      pass(TriageOutcome.replied, () => applied.then((_) => read.undo()));
    }),
  );

  /// «Leggi tutto»: back from it the card is the same; the next one when the Conversazione left the posta in arrivo,
  /// with an Azione there that Annulla takes back.
  void openWhole() => unawaited(
    _over((entry) async {
      final (a, c) = keyOf(entry);
      final account = entry.account;
      final before = await messagesOf(a, c, view: inboxLabelId);
      GetIt.I<ConversationLabelIntents>().track((accountId: a, conversationId: c));
      await widget.onOpenConversation(a, c);
      final after = await messagesOf(a, c);
      final own = await ownLabels(a);
      if (!mounted || after.any((m) => m.labelIds.contains(inboxLabelId))) return;
      if (after.isEmpty) return stepOver();
      final deleted = messagesNow(before, after).values.any((m) => m.labelIds.contains(trashLabelId));
      // Put in a folder, on a Provider with them.
      final from = labelledFrom(a, c, before);
      if (!deleted && account.provider.labelsAreFolders && labelsChanged(from, after, own: own)) {
        final added = labelsAdded(from, after, own: own);
        return _passOver(TriageOutcome.labelled, () => undoLabels(account, c, before), added: added);
      }
      final snoozed = after.any((m) => m.labelIds.contains(snoozedLabelId));
      final (action, outcome) = deleted
          ? (const Delete(), TriageOutcome.deleted)
          : snoozed
          ? (const Snooze(), TriageOutcome.snoozed)
          : (const Archive(), TriageOutcome.archived);
      _passOver(outcome, TriageAct.done(account, c, action, before: before, after: after).undo);
    }),
  );
}
