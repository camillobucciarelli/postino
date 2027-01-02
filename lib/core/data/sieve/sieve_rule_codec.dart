import '../../domain/rules/rule_content.dart';
import '../../domain/rules/rule_trait.dart';

/// Where the Azioni of a Regola put the message: the folder of its Etichetta, Archivio or the Cestino, by its path on
/// the server; null when it stays.
typedef SieveRule = ({String id, RuleContent content, String? folder});

/// Between a Regola and Sieve (RFC 5228): the test and the actions that say it.
abstract final class SieveRuleCodec() {
  /// The Sieve extensions each trait needs; the others need none.
  static const extensionsByTrait = {
    RuleTraitKind.hasAttachment: {'mime', 'foreverypart'},
    RuleTraitKind.applyLabel: {'fileinto'},
    RuleTraitKind.archive: {'fileinto'},
    RuleTraitKind.delete: {'fileinto'},
    RuleTraitKind.star: {'imap4flags'},
    RuleTraitKind.markRead: {'imap4flags'},
  };

  /// The extensions [content] needs.
  static Set<String> extensionsOf(RuleContent content) => {
    for (final t in [...content.conditions, ...content.actions]) ...?extensionsByTrait[t.kind],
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

  /// The command that does [action] once when all the conditions of [content] hold.
  static String when(RuleContent content, String action) {
    final tests = [
      if (content.from.isNotEmpty) _addressTest('"From"', content.from),
      if (content.to.isNotEmpty) _addressTest('["To", "Cc"]', content.to),
      if (content.subject.isNotEmpty) 'header :contains "Subject" ${quoted(content.subject)}',
    ];
    // Without the `break` a message with two attachments would be handled twice.
    final command = content.hasAttachment ? 'foreverypart { if $_attachedPart { $action break; } }' : action;
    return switch (tests) {
      [] => command,
      [final test] => 'if $test { $command }',
      _ => 'if allof (${tests.join(', ')}) { $command }',
    };
  }

  /// Whether a part is what the app calls an attachment (`imapAttachments`): marked so, or with a name and no
  /// Content-ID, which the images of a signature have. The name is that of Content-Type only when Content-Disposition
  /// gives none. A multipart is looked inside, whatever its own headers say. Sieve counts two things more, and so does
  /// `SieveRuleMail`: a part marked so that is empty and without a name, and the attachments of a forwarded message.
  static const _attachedPart =
      'allof (not header :mime :type :is "Content-Type" "multipart", '
      'anyof (header :mime :type :is "Content-Disposition" "attachment", '
      'allof (not exists :mime "Content-ID", '
      'anyof (header :mime :param "filename" :matches "Content-Disposition" "?*", '
      'allof (not header :mime :param "filename" :matches "Content-Disposition" "*", '
      'header :mime :param "name" :matches "Content-Type" "?*")))))';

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
