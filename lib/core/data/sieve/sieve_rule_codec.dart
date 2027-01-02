import '../../domain/rules/rule_content.dart';
import '../../domain/rules/rule_trait.dart';

/// Where the Azioni of a Regola put the message: the folder of its Etichetta, Archivio or the Cestino, by its path on
/// the server; null when it stays.
typedef SieveRule = ({String id, RuleContent content, String? folder});

/// Between a Regola and Sieve (RFC 5228): the test and the actions that say it.
abstract final class SieveRuleCodec() {
  /// The Sieve extension each trait needs; the others need none.
  static const extensionOf = {
    RuleTraitKind.hasAttachment: 'mime',
    RuleTraitKind.applyLabel: 'fileinto',
    RuleTraitKind.archive: 'fileinto',
    RuleTraitKind.delete: 'fileinto',
    RuleTraitKind.star: 'imap4flags',
    RuleTraitKind.markRead: 'imap4flags',
  };

  /// The extensions [content] needs.
  static Set<String> extensionsOf(RuleContent content) => {
    for (final t in [...content.conditions, ...content.actions]) ?extensionOf[t.kind],
  };

  /// [content] as the script gives it back: a domain always with its «@», and no Archivia with an Etichetta, which is a
  /// folder and already takes the message out of the posta in arrivo.
  static RuleContent kept(RuleContent content) => RuleContent(
    from: _address(content.from),
    to: _address(content.to),
    subject: content.subject,
    hasAttachment: content.hasAttachment,
    labelId: content.labelId,
    archive: content.archive && content.labelId == null,
    star: content.star,
    markRead: content.markRead,
    delete: content.delete,
  );

  static String _address(String text) =>
      text.isEmpty || text.contains('@') ? text.toLowerCase() : '@$text'.toLowerCase();

  /// The test that holds when all the conditions of [content] do.
  static String testOf(RuleContent content) {
    final tests = [
      if (content.from.isNotEmpty) _addressTest('"From"', content.from),
      if (content.to.isNotEmpty) _addressTest('["To", "Cc"]', content.to),
      if (content.subject.isNotEmpty) 'header :contains "Subject" ${quoted(content.subject)}',
      // ponytail: an attachment sent as `inline` with a name (Apple Mail) is missed: `:anychild` cannot tell it from the
      // image of a signature. `foreverypart` could, part by part, if it matters.
      if (content.hasAttachment) 'header :mime :anychild :type :is "Content-Disposition" "attachment"',
    ];
    return tests.length == 1 ? tests.single : 'allof (${tests.join(', ')})';
  }

  /// A whole domain is compared, never a part of it: `@acme.com` takes neither `notacme.com` nor `acme.com.evil.org`.
  static String _addressTest(String headers, String wanted) => wanted.startsWith('@')
      ? 'address :domain :is $headers ${quoted(wanted.substring(1))}'
      : 'address :all :is $headers ${quoted(wanted)}';

  /// The flags [content] puts on the message, as the argument of `addflag`; null when none.
  static String? flagsOf(RuleContent content) {
    final flags = [if (content.star) quoted(r'\Flagged'), if (content.markRead) quoted(r'\Seen')];
    return flags.isEmpty ? null : '[${flags.join(', ')}]';
  }

  /// [text] as a quoted string, UTF-8 as it is: the names of the folders too, which IMAP alone writes in UTF-7.
  static String quoted(String text) => '"${text.replaceAll(r'\', r'\\').replaceAll('"', r'\"')}"';
}
