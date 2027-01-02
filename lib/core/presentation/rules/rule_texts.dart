import '../../../i18n/strings.g.dart';
import '../../domain/account.dart';

/// What the texts of the Regole say by Provider: the one place that tells them apart.
class const RuleTexts._({
  /// Above the list, and under the form.
  required final String intro,
  required final String note,

  /// Why an Etichetta, which is a folder, and Archivia exclude each other; null where they do not.
  required final String? folder,

  /// When the Stella comes, if not at once.
  required final String? star,

  /// Offline, with the latest list and without.
  required final String offline,
  required final String offlineEmpty,

  /// Over the Regole that Postino only shows, and where one of them opens, if it does.
  required final String othersTitle,
  required final String? othersHint,
  required final String auth,
  required final String unsure,
  required final String gone,
  required final String denied,
  required final String cancelled,
  required final String Function(String address) wrongAccount,
  required final String Function(String reason) other,

  /// After an Annulla in the Sessione di smistamento, that the Regola is still there.
  required final String stays,
}) {
  /// The texts for the Regole of [provider].
  factory of(Translations t, ProviderKind provider) => switch (provider) {
    ProviderKind.imap || ProviderKind.icloud => RuleTexts._server(t),
    ProviderKind.microsoft => RuleTexts._web(
      t,
      webmail: 'Outlook',
      company: 'Microsoft',
      intro: t.regole.introOutlook,
      note: t.regole.noteOutlook,
      folder: t.regole.folderOutlook,
      star: t.regole.starOutlook,
    ),
    ProviderKind.gmail => RuleTexts._web(
      t,
      webmail: 'Gmail',
      company: 'Google',
      intro: t.regole.intro,
      note: t.regole.note,
    ),
  };

  /// On a webmail that [company] runs and gives the permission for.
  factory _web(
    Translations t, {
    required String webmail,
    required String company,
    required String intro,
    required String note,
    String? folder,
    String? star,
  }) {
    final r = t.regole;
    return RuleTexts._(
      intro: intro,
      note: note,
      folder: folder,
      star: star,
      offline: r.offlineBody(webmail: webmail),
      offlineEmpty: r.offlineEmptyBody(webmail: webmail),
      othersTitle: r.webTitle(webmail: webmail),
      othersHint: r.webHint(webmail: webmail),
      auth: r.failedAuth(webmail: webmail),
      unsure: r.failedUnsure(webmail: webmail),
      gone: r.failedGone(webmail: webmail),
      denied: r.failedDenied(company: company, webmail: webmail),
      cancelled: r.failedCancelled(company: company),
      wrongAccount: (address) => r.failedWrongAccount(company: company, address: address),
      other: (reason) => r.failedOther(webmail: webmail, reason: reason),
      stays: t.smistamento.rule.staysTitle(webmail: webmail),
    );
  }

  /// On the mail server itself (Sieve): no name to give it, and no permission to ask, only the access of the Account.
  factory _server(Translations t) {
    final r = t.regole;
    return RuleTexts._(
      intro: r.introSieve,
      note: r.noteSieve,
      folder: r.folderSieve,
      star: null,
      offline: r.offlineBodySieve,
      offlineEmpty: r.offlineEmptyBodySieve,
      othersTitle: r.elsewhereTitle,
      othersHint: null,
      auth: r.failedAuthSieve,
      unsure: r.failedUnsureSieve,
      gone: r.failedGoneSieve,
      denied: r.failedAuthSieve,
      cancelled: r.failedAuthSieve,
      wrongAccount: (_) => r.failedAuthSieve,
      other: (reason) => r.failedOtherSieve(reason: reason),
      stays: t.smistamento.rule.staysTitleSieve,
    );
  }
}
