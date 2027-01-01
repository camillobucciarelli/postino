import '../../../core/domain/inbox_repository.dart';
import 'inbox_sections.dart';
import 'triage_outcome.dart';
import 'triage_rule.dart';

/// A Sessione di smistamento (#442): the Conversazioni da leggere of a view as it started, the oldest first, one at a
/// time. The cards stay those: mail that arrives meanwhile is not added, one gone meanwhile is stepped over. Annulla
/// goes back card by card, to the first; the cards that a Regola created here took are one step (#447).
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
  final _steps =
      <({int at, TriageOutcome outcome, Set<int> swept, List<TriageRule> rules, Future<bool> Function() undo})>[];

  /// The cards a Regola took, wherever they are in the deck.
  final _swept = <int>{};

  /// The Regole created in the Sessione, once each. Annulla never takes one off: it stays on the Provider.
  final created = <TriageRule>{};

  /// The card in front; null once they are over.
  InboxEntry? get current => _at < cards.length ? cards[_at] : null;

  /// The number of the card in front, from 1 (the last one's once they are over).
  int get number => current == null ? cards.length : _at + 1;

  /// How many cards were gone through.
  int get done => _at;

  /// How many cards are behind the one in front.
  int get behind => current == null ? 0 : cards.length - _at - 1 - _swept.where((i) => i > _at).length;

  /// The cards still to do, the one in front first.
  List<InboxEntry> get left => [
    for (var i = _at; i < cards.length; i++)
      if (!_swept.contains(i)) cards[i],
  ];

  /// The Regole that would do what the last step did, when that is at least the second time. Steps taken back, and
  /// the cards a Regola took, do not count.
  List<TriageRule> get repeated => [
    for (final rule in _steps.lastOrNull?.rules ?? const <TriageRule>[])
      if (repeats(rule)) rule,
  ];

  /// Whether at least two steps did what [rule] would.
  bool repeats(TriageRule rule) => _steps.where((s) => s.rules.contains(rule)).length > 1;

  /// Whether there is something to take back.
  bool get canUndo => _steps.isNotEmpty;

  /// How many Conversazioni each outcome took, in the order of [TriageOutcome].
  Map<TriageOutcome, int> get counts => {
    for (final o in TriageOutcome.values)
      if (_steps.where((s) => s.outcome == o).fold(0, (n, s) => n + (s.swept.isEmpty ? 1 : s.swept.length)) case final n
          when n > 0)
        o: n,
  };

  /// The card in front is done with [outcome], which [undo] takes back: on to the next one that is [still] to do.
  /// [rules]: the Regole that would do the same.
  void pass(
    TriageOutcome outcome, {
    required Future<bool> Function() undo,
    required bool Function(InboxEntry) still,
    List<TriageRule> rules = const [],
  }) {
    _steps.add((at: _at, outcome: outcome, swept: const {}, rules: rules, undo: undo));
    stepOver(still: still);
  }

  /// A Regola took those of [left] with these [keys], with [outcome]: they leave together, and [undo] brings them
  /// back in one step.
  void sweep(
    Set<ConversationKey> keys,
    TriageOutcome outcome, {
    required Future<bool> Function() undo,
    required bool Function(InboxEntry) still,
  }) {
    final swept = {
      for (var i = _at; i < cards.length; i++)
        if (!_swept.contains(i) && keys.contains(keyOf(cards[i]))) i,
    };
    if (swept.isEmpty) return;
    _steps.add((at: _at, outcome: outcome, swept: swept, rules: const [], undo: undo));
    _swept.addAll(swept);
    if (swept.contains(_at)) stepOver(still: still);
  }

  /// On to the next card that is [still] to do, saying nothing of the one in front (it left the view elsewhere).
  void stepOver({required bool Function(InboxEntry) still}) {
    _at++;
    while (current != null && (_swept.contains(_at) || !still(current!))) {
      _at++;
    }
  }

  /// Annulla: takes the outcome of the last step back, then its card is in front again; false when that could not be
  /// done, and nothing changed. One at a time, with no [pass] meanwhile.
  Future<bool> back() async {
    final step = _steps.lastOrNull;
    if (step == null || !await step.undo()) return false;
    _steps.removeLast();
    _swept.removeAll(step.swept);
    _at = step.at;
    return true;
  }
}
