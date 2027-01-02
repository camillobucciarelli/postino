import 'rule_content.dart';

// The texts a Regola's conditions accept: only plain ones, so that a Provider never reads one as a search operator
// and Postino can read back every Regola it writes.

const _word = r'[^\s@"(){}|,;:<>\\*]';

final _sender = RegExp('^(?:(?!-)$_word+@|@)?(?!-)(?:(?!\\.)$_word)+(?:\\.(?:(?!\\.)$_word)+)+\$');

/// Whether [text] is one address (`nome@dominio.it`) or one domain (`@dominio.it`, `dominio.it`).
bool isAddressOrDomain(String text) => _sender.hasMatch(text);

/// [text], an address or a domain, in lower case and a domain always with its «@»: it is only itself, without what comes
/// before it.
String addressOrWholeDomain(String text) =>
    text.isEmpty || text.contains('@') ? text.toLowerCase() : '@$text'.toLowerCase();

/// Whether [text] is a plain phrase for the subject: no quotes, brackets or bars, no OR and AND, no minus before a word.
bool isPlainSubject(String text) =>
    text.isNotEmpty &&
    !text.contains(RegExp(r'["(){}|\\*]')) &&
    !RegExp(r'(^|\s)-').hasMatch(text) &&
    !text.contains(RegExp(r'(^|\s)(OR|AND)(\s|$)'));

/// Whether the form would accept the texts of [c], so that a Regola read from the Provider can be edited.
bool isPlainContent(RuleContent c) =>
    (c.from.isEmpty || isAddressOrDomain(c.from)) &&
    (c.to.isEmpty || isAddressOrDomain(c.to)) &&
    (c.subject.isEmpty || isPlainSubject(c.subject));
