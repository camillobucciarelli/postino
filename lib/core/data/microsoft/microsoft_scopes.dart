/// The permission on the rules of Outlook, their list included (ADR 0010): asked only for the Regole.
const microsoftRulesScope = 'MailboxSettings.ReadWrite';

/// Whether [scopes] have [scope]: they come back with or without the Graph prefix, in any case.
bool hasMicrosoftScope(Iterable<String> scopes, String scope) =>
    scopes.any((s) => s.toLowerCase().replaceFirst('https://graph.microsoft.com/', '') == scope.toLowerCase());
