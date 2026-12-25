import '../account.dart';
import '../result.dart';
import 'mail_rule.dart';
import 'rule_content.dart';
import 'rule_saved.dart';

/// The Regole of the Accounts (ADR 0010): they live on the Provider; here is only a copy of the latest list, to read
/// offline.
abstract interface class RulesRepository() {
  /// Interfaccia: nessuno stato da costruire.
  this;

  /// Whether the Provider of [account] has Regole.
  bool supports(Account account);

  /// Where the user changes on the web the Regole that Postino cannot express.
  Uri? webPage(Account account);

  /// The latest list known here of [accountId], then each change; null before the first one.
  Stream<List<MailRule>?> watch(String accountId);

  /// Reads the list again from the Provider, with the permission the Account already has.
  Future<Result<void>> refresh(String accountId);

  /// Asks the user for the permission that the Regole of [accountId] need. Asked again, the browser opens again: the
  /// first page may have been closed without an answer.
  Future<Result<void>> allow(String accountId);

  /// The answer of the latest [allow] still open in the browser, which outlives the page that asked; null if there is none.
  Future<Result<void>>? allowing(String accountId);

  /// [content] as the Provider of [accountId] gives it back once saved, to compare it with those of the list.
  RuleContent kept(String accountId, RuleContent content);

  /// The ids of the messages of the posta in arrivo that [content] matches now.
  Future<Result<List<String>>> matching(String accountId, RuleContent content);

  /// Creates the Regola, or changes [replacing]: where it is if the Provider can, else the new one is created, then the
  /// old one deleted. Then applies it
  /// once to [messageIds]. Asks the user for the permission if it is missing. [Err]: the Regola was not saved.
  Future<Result<RuleSaved>> save(
    String accountId,
    RuleContent content, {
    MailRule? replacing,
    List<String> messageIds = const [],
  });

  /// Deletes [rule], which must be editable. Asks the user for the permission if it is missing.
  Future<Result<void>> delete(String accountId, MailRule rule);
}
