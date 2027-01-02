import '../../domain/account.dart';

/// Whether the list needs a permission of its own, and the Stella of a Regola arrives when Postino syncs (#445).
bool rulesOfOutlook(ProviderKind provider) => provider == ProviderKind.microsoft;

/// Whether the Regole are on a server that the user can give by hand (Sieve, #446).
bool rulesOnServer(ProviderKind provider) => provider == ProviderKind.imap;
