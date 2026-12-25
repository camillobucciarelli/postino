import 'package:get_it/get_it.dart';

import '../../domain/account.dart';
import '../../domain/password_provider.dart';
import '../../domain/rules/rules_backend.dart';
import '../gmail/gmail_rules.dart';
import '../microsoft/graph_rules.dart';

/// Whether [provider] has Regole here (ADR 0010).
// ponytail: Sieve (#446) adds its backend below.
bool rulesOn(ProviderKind provider) => provider == ProviderKind.gmail || provider == ProviderKind.microsoft;

/// Where the user changes the Regole of [account] on the web.
Uri? rulesPageOf(Account account) => switch (account.provider) {
  ProviderKind.gmail => Uri.https('mail.google.com', '/mail/u/', {
    'authuser': account.address,
  }).replace(fragment: 'settings/filters'),
  // Personal accounts and those of work or school have their mail on two sites.
  ProviderKind.microsoft => Uri.https(
    oauthProviderFor(account.address) == ProviderKind.microsoft ? 'outlook.live.com' : 'outlook.office.com',
    '/mail/options/mail/rules',
  ),
  _ => null,
};

/// The Regole of the Account [accountId], made for each use: nothing of a removed Account stays in memory. Tests register fakes by
/// Account id beforehand. The one place that picks the concrete backend.
RulesBackend rulesBackendFor(String accountId) {
  final g = GetIt.I;
  if (g.isRegistered<RulesBackend>(instanceName: accountId)) return g<RulesBackend>(instanceName: accountId);
  return accountId.startsWith('${ProviderKind.microsoft.name}:')
      ? GraphRules(accountId, g(), g(), g())
      : GmailRules(accountId, g(), g(), g());
}
