import '../../../core/domain/inbox_repository.dart';
import 'inbox_sections.dart';

/// What happened to a Conversazione in a Sessione di smistamento.
enum TriageOutcome() {
  archived,
  read,
  starred,
  unstarred,
  labelled,
  deleted,
  snoozed,
  replied,
  skipped;

  /// Whether the Conversazione may still be da leggere: the Sessione does not show it again.
  bool get staysUnread => this == starred || this == unstarred || this == labelled || this == skipped;
}

/// A Sessione di smistamento (#442): the Conversazioni da leggere of a view as it started, the oldest first, one at a
/// time. The cards stay those: mail that arrives meanwhile is not added, one gone meanwhile is stepped over. Annulla
/// goes back card by card, to the first.
class TriageSession(final List<InboxEntry> cards, {required final DateTime startedAt}) {
  /// What is da leggere in [inbox], the oldest first, without what an unfinished Sessione already went past; all of
  /// it when it went past everything.
  static List<InboxEntry> deck(List<InboxEntry> inbox, {required bool Function(InboxEntry entry) passed}) {
    final unread = InboxSections.of(inbox).all(InboxSection.unread).reversed.toList();
    final left = [
      for (final e in unread)
        if (!passed(e)) e,
    ];
    return left.isEmpty ? unread : left;
  }

  var _at = 0;
  final _steps = <({int at, TriageOutcome outcome, Future<bool> Function() undo})>[];

  /// The card in front; null once they are over.
  InboxEntry? get current => _at < cards.length ? cards[_at] : null;

  /// The number of the card in front, from 1 (the last one's once they are over).
  int get number => current == null ? cards.length : _at + 1;

  /// How many cards were gone through.
  int get done => _at;

  /// How many cards are behind the one in front.
  int get behind => current == null ? 0 : cards.length - _at - 1;

  /// Whether there is something to take back.
  bool get canUndo => _steps.isNotEmpty;

  /// How many Conversazioni each outcome took, in the order of [TriageOutcome].
  Map<TriageOutcome, int> get counts => {
    for (final o in TriageOutcome.values)
      if (_steps.where((s) => s.outcome == o).length case final n when n > 0) o: n,
  };

  /// The card in front is done with [outcome], which [undo] takes back: on to the next one that is [still] to do.
  void pass(TriageOutcome outcome, {required Future<bool> Function() undo, required bool Function(InboxEntry) still}) {
    _steps.add((at: _at, outcome: outcome, undo: undo));
    stepOver(still: still);
  }

  /// On to the next card that is [still] to do, saying nothing of the one in front (it left the view elsewhere).
  void stepOver({required bool Function(InboxEntry) still}) {
    _at++;
    while (current != null && !still(current!)) {
      _at++;
    }
  }

  /// Annulla: takes the outcome of the last step back, then its card is in front again; false when that could not be
  /// done, and nothing changed. One at a time, with no [pass] meanwhile.
  Future<bool> back() async {
    final step = _steps.lastOrNull;
    if (step == null || !await step.undo()) return false;
    _steps.removeLast();
    _at = step.at;
    return true;
  }
}
