import 'package:get_it/get_it.dart';

import '../../domain/account.dart';
import '../../domain/password_provider.dart';
import '../../domain/rules/rules_backend.dart';
import '../gmail/gmail_rules.dart';
import '../imap/imap_session.dart';
import '../microsoft/graph_rules.dart';
import '../sieve/sieve_connection.dart';
import '../sieve/sieve_rules.dart';
import 'rules_server_store.dart';

/// Whether [provider] may have Regole (ADR 0010). Whether an IMAP server does, only asking it tells; iCloud never does:
/// Apple offers no service for them.
bool rulesOn(ProviderKind provider) => provider != ProviderKind.icloud;

/// Where the user changes the Regole of [account] on the web; null where Postino knows no page (IMAP).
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
  final imap = '${ProviderKind.imap.name}:';
  if (accountId.startsWith(imap)) {
    return SieveRules(
      SieveConnection(
        accountId,
        // `accountIdOf`: what follows the Provider is the address.
        accountId.substring(imap.length),
        g(),
        server: () => RulesServerStore(g()).read(accountId),
        connect: g.isRegistered<ImapConnector>() ? g<ImapConnector>() : connectImap,
      ),
    );
  }
  return accountId.startsWith('${ProviderKind.microsoft.name}:')
      ? GraphRules(accountId, g(), g(), g())
      : GmailRules(accountId, g(), g(), g());
}
