import '../result.dart';
import 'mail_rule.dart';
import 'rule_content.dart';
import 'rules_backend.dart';

/// The Regole of a Provider that changes one where it is, keeping its place among the others (Outlook, Sieve): there are never
/// two of it, as there may be on Gmail, where an edit creates one and deletes the other.
abstract interface class RulesInPlace() implements RulesBackend {
  /// Interfaccia: nessuno stato da costruire.
  this;

  /// Makes the Regola [id] say [content]. [NotFoundFailure] when it is gone, or was changed elsewhere into one that
  /// Postino cannot express.
  Future<Result<MailRule>> update(String id, RuleContent content);
}
