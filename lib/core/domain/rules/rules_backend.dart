import '../result.dart';
import 'mail_rule.dart';
import 'rule_content.dart';

/// The Regole of one Account on its Provider (ADR 0010): filters on Gmail, rules of the
/// posta in arrivo on Outlook, a Sieve script on an IMAP server. Nothing is kept here nor queued.
/// A call without the permission for it is a [RulesScopeFailure].
abstract interface class RulesBackend() {
  /// Interfaccia: nessuno stato da costruire.
  this;

  /// Whether a write that lacks the permission asks the user for it: on Gmail, whose list needs none. Where the list
  /// needs it too, only the user asks, from the list.
  bool get writesAskPermission;

  /// [content] as the Provider gives it back once saved.
  RuleContent kept(RuleContent content);

  /// Every Regola of the Account, those Postino cannot express included.
  Future<Result<List<MailRule>>> list();

  /// Creates a Regola that says [content].
  Future<Result<MailRule>> create(RuleContent content);

  /// Deletes the Regola [id]; one already gone counts as deleted.
  Future<Result<void>> delete(String id);

  /// The ids of the messages now in the posta in arrivo that the conditions of [content] match.
  Future<Result<List<String>>> matching(RuleContent content);

  /// Applies the Azioni of [content] to those of [messageIds] that [matching] still finds.
  Future<Result<void>> apply(RuleContent content, List<String> messageIds);
}
