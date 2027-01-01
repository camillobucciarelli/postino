import '../../../core/domain/inbox_repository.dart';
import '../../../core/domain/mail_action.dart';
import '../../../core/domain/message.dart';
import '../../../core/domain/rules/rule_content.dart';
import 'triage_act.dart';
import 'triage_labels.dart';

/// The Azioni of a Regola just created on the cards it took (#447), each as the Sessione does them: here at once and
/// queued, with one Annulla for all of them. The Provider applies a Regola to new mail only (ADR 0010).
class TriageRuleAct(final RuleContent content, final List<InboxEntry> cards) {
  /// By card, what takes back each Azione done, in order; gone once it did.
  final _undos = <List<Future<bool> Function()>>[];
  final _acts = <TriageAct>[];

  // ponytail: one Conversazione after the other, each with its fetch of the older messages, as the Azioni by hand.
  Future<void> apply() async {
    for (final card in cards) {
      final undos = <Future<bool> Function()>[];
      _undos.add(undos);
      // Those that leave the messages where they are first; the Etichetta is a folder on some Providers.
      if (content.star) undos.add(await _act(card, const Star()));
      if (content.markRead) undos.add(await _act(card, const MarkRead()));
      if (content.labelId case final id?) undos.add(await _label(card, id));
      if (content.archive) undos.add(await _act(card, const Archive()));
      if (content.delete) undos.add(await _act(card, const Delete()));
    }
  }

  Future<Future<bool> Function()> _act(InboxEntry card, MailAction action) async {
    final act = TriageAct(card.account, card.message.conversationId, action);
    _acts.add(act);
    await act.apply();
    return act.undo;
  }

  Future<Future<bool> Function()> _label(InboxEntry card, String labelId) async {
    final InboxEntry(:account, message: Message(:conversationId)) = card;
    final before = await applyLabel(account, conversationId, labelId);
    return () => undoLabels(account, conversationId, before);
  }

  /// Annulla; call it once [apply] is done. False when some messages could not be brought here again: then no card
  /// comes back, as they stay out of the Sessione together.
  Future<bool> undo() async {
    for (final act in _acts) {
      if (!await act.bringHere()) return false;
    }
    for (final undos in _undos) {
      while (undos.isNotEmpty && await undos.last()) {
        undos.removeLast();
      }
    }
    return _undos.every((undos) => undos.isEmpty);
  }
}
