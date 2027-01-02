import '../result.dart';
import 'rules_in_place.dart';
import 'rules_status.dart';

/// The Regole of a Provider that keeps them in a script it runs on the new mail (Sieve, ADR 0010). Another program may
/// have a script of its own there: a [create] that needs to touch it is a [RulesConfirmFailure], and only [activate]
/// does.
abstract interface class RulesByScript() implements RulesInPlace {
  /// Interfaccia: nessuno stato da costruire.
  this;

  /// What the server can do and whether it runs the Regole of Postino now; a [RulesServerFailure] when Postino finds no
  /// service for them.
  Future<Result<RulesStatus>> status();

  /// Makes the server run the Regole of Postino, after the user confirmed it: the active script of someone else gets the
  /// call to them, and no other change. Nothing is written when they already run.
  Future<Result<void>> activate();
}
