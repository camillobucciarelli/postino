import 'dart:async';

/// One write at a time for each Account: a script is read, changed and written back whole, so two at once would lose a
/// Regola. A write that fails leaves the turn to the next one.
class RulesTurns() {
  /// The end of the latest write asked, by Account; only while there is one.
  final _last = <String, Future<void>>{};

  /// [write], after those asked before it. It must not wait for another turn of [accountId].
  Future<T> take<T>(String accountId, Future<T> Function() write) async {
    final before = _last[accountId];
    final done = Completer<void>();
    final mine = _last[accountId] = done.future;
    try {
      await before;
      return await write();
    } finally {
      if (identical(_last[accountId], mine)) unawaited(_last.remove(accountId));
      done.complete();
    }
  }
}
