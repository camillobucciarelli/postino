import 'package:injectable/injectable.dart';

/// One at a time: connecting an Account (its credentials and its row) and removing one (ADR 0016), so a removal
/// never deletes the credentials a reconnection has just written.
// ponytail: one global lock, not one per Account; the two hold it only for a few writes.
@lazySingleton
class AccountsLock() {
  /// The last job, null when none waits or runs: a job on a free lock starts at once, and is not tied to the zone the
  /// lock was created in (in a widget test, the real one: the job would stay halfway, holding the database).
  Future<void>? _tail;

  /// Runs [op] after the ones before it; an error stays with its caller and does not block the next.
  Future<T> run<T>(Future<T> Function() op) {
    final result = switch (_tail) {
      null => Future.sync(op),
      final before => before.then((_) => op()),
    };
    late final Future<void> done;
    void free() {
      if (identical(_tail, done)) _tail = null;
    }

    _tail = done = result.then<void>((_) => free(), onError: (_) => free());
    return result;
  }
}
