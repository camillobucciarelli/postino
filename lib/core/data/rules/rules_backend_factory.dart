import 'package:get_it/get_it.dart';

import '../../domain/account.dart';
import '../../domain/rules/rules_backend.dart';
import '../gmail/gmail_rules.dart';

/// Whether [provider] has Regole here (ADR 0010).
// ponytail: Microsoft (#445) and Sieve (#446) add their backend below.
bool rulesOn(ProviderKind provider) => provider == ProviderKind.gmail;

/// Where the user changes the Regole of [account] on the web.
Uri? rulesPageOf(Account account) => switch (account.provider) {
  ProviderKind.gmail => Uri.https('mail.google.com', '/mail/u/', {
    'authuser': account.address,
  }).replace(fragment: 'settings/filters'),
  _ => null,
};

/// The Regole of the Account [accountId], made for each use: nothing of a removed Account stays in memory. Tests
/// register fakes by Account id beforehand. The one place that picks the concrete backend.
RulesBackend rulesBackendFor(String accountId) {
  final g = GetIt.I;
  return g.isRegistered<RulesBackend>(instanceName: accountId)
      ? g<RulesBackend>(instanceName: accountId)
      : GmailRules(accountId, g(), g(), g());
}
