import '../../../core/domain/account.dart';

/// How the texts of the Regole name a Provider: its mail, where the Regole are, and who gives the permission.
typedef RuleProvider = ({String webmail, String company});

RuleProvider ruleProviderOf(ProviderKind provider) => switch (provider) {
  ProviderKind.microsoft => (webmail: 'Outlook', company: 'Microsoft'),
  _ => (webmail: 'Gmail', company: 'Google'),
};

/// Whether an Etichetta is a folder, so that applying one already takes the message out of the posta in arrivo, and
/// whether the Stella of a Regola arrives when Postino syncs (#445).
bool rulesOfOutlook(ProviderKind provider) => provider == ProviderKind.microsoft;
