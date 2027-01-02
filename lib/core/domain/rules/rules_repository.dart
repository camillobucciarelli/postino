import '../account.dart';
import '../result.dart';
import 'mail_rule.dart';
import 'rule_content.dart';
import 'rule_saved.dart';
import 'rules_server.dart';
import 'rules_status.dart';

/// The Regole of the Accounts (ADR 0010): they live on the Provider; here is only a copy of the latest list, to read
/// offline.
abstract interface class RulesRepository() {
  /// Interfaccia: nessuno stato da costruire.
  this;

  /// Whether the Provider of [account] may have Regole; on IMAP only [status] tells whether its server does.
  bool supports(Account account);

  /// Where the user changes on the web the Regole that Postino cannot express.
  Uri? webPage(Account account);

  /// The latest list known here of [accountId], then each change; null before the first one.
  Stream<List<MailRule>?> watch(String accountId);

  /// Reads the list again from the Provider, with the permission the Account already has, and what the Provider leaves to
  /// the Regole.
  Future<Result<RulesStatus>> refresh(String accountId);

  /// What the latest [refresh] found, or a new one if the server has not answered yet since Postino started. Only IMAP has
  /// something to ask: the others always run every Regola.
  Future<Result<RulesStatus>> status(String accountId);

  /// Makes the server of an IMAP Account run the Regole of Postino again, after the user asked for it; [foreign]: and was
  /// told that the script of someone else gets the call to them, else a [RulesConfirmFailure].
  Future<Result<void>> activate(String accountId, {required bool foreign});

  /// Where the user said that the service for the Regole of an IMAP Account is, then each change; null: on the server of
  /// the mail. On this device only, gone with the Account.
  Stream<RulesServer?> watchServer(String accountId);

  /// Changes it; null goes back to the server of the mail.
  Future<void> setServer(String accountId, RulesServer? server);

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
  ///
  /// A [RulesConfirmFailure] wrote nothing: once the user says yes, the same call with it as [confirmed] makes the server
  /// run the Regole of Postino ([activate]), then saves.
  Future<Result<RuleSaved>> save(
    String accountId,
    RuleContent content, {
    MailRule? replacing,
    List<String> messageIds = const [],
    RulesConfirmFailure? confirmed,
  });

  /// Deletes [rule], which must be editable. Asks the user for the permission if it is missing.
  Future<Result<void>> delete(String accountId, MailRule rule);
}
