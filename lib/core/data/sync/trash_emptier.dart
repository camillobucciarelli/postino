import 'dart:async';

import '../../domain/error_log.dart';
import 'trash_emptying.dart';

/// The Svuota Cestino running (#378), one at a time per Account; in memory only: the app killed halfway, what was
/// deleted is gone and the rest waits for the user to ask again.
class TrashEmptier(
  final ErrorLog _log, {
  required final TrashEmptying Function(String accountId) _emptying,

  /// Called at the end, whatever it was: the sync brings what changed in the Cestino meanwhile.
  required final void Function(String accountId) _onEnd,
}) {
  /// `emptying` makes the emptying of an Account; `onEnd` runs after each one.
  this;

  final _running = <String, ({TrashEmptying emptying, Future<bool> done})>{};

  /// By Account, what each [moving] still going may put in the Cestino.
  final _moving = <String, List<Set<String>>>{};
  final _changes = StreamController<Set<String>>.broadcast();

  /// Empties the Account's Cestino, or joins the emptying already running; true when everything confirmed is gone.
  Future<bool> empty(String accountId) {
    if (_running[accountId] case final running?) return running.done;
    final emptying = _emptying(accountId);
    for (final ids in _moving[accountId] ?? const <Set<String>>[]) {
      unawaited(emptying.acted(ids, forGood: false));
    }
    final done = _run(accountId, emptying);
    _running[accountId] = (emptying: emptying, done: done);
    _changes.add(_accounts);
    return done;
  }

  Future<bool> _run(String accountId, TrashEmptying emptying) async {
    // After [_running] has it.
    await null;
    try {
      return await emptying.run();
    } on Object catch (e, s) {
      _log.record(e, stack: s, context: 'svuota Cestino');
      return false;
    } finally {
      _running.remove(accountId);
      _changes.add(_accounts);
      _onEnd(accountId);
    }
  }

  /// The user acts on [messageIds] of the Account: a running emptying leaves them alone from now, and the change waits for
  /// the answer ([TrashEmptying.acted]); null when none runs. With Elimina definitivamente ([forGood]) they go on their own.
  Future<void>? acted(String accountId, Iterable<String> messageIds, {required bool forGood}) =>
      _running[accountId]?.emptying.acted(messageIds.toSet(), forGood: forGood);

  /// Runs [move], which moves [messageIds] on the Provider outside the queue: an emptying running, or that starts before
  /// it ends, leaves them alone.
  Future<T> moving<T>(String accountId, Iterable<String> messageIds, Future<T> Function() move) async {
    final ids = messageIds.toSet();
    final all = (_moving[accountId] ??= [])..add(ids);
    try {
      await acted(accountId, ids, forGood: false);
      return await move();
    } finally {
      all.remove(ids);
    }
  }

  Set<String> get _accounts => _running.keys.toSet();

  /// The Accounts being emptied now, then at every change.
  Stream<Set<String>> watch() => Stream.multi((listener) {
    listener.add(_accounts);
    final changes = _changes.stream.listen(listener.add);
    listener.onCancel = changes.cancel;
  });
}
