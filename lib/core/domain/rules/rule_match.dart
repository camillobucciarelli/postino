import '../mailbox.dart';
import '../message.dart';
import 'rule_content.dart';

/// Whether the conditions of [rule] hold for [message], as the Provider reads them. A Regola with none matches nothing.
/// [wholeWords]: the subject must have the words of the Regola in a row (Gmail), not just its text anywhere (Outlook).
/// [asciiCase]: only the ASCII letters are the same in both cases (Sieve, RFC 4790 9.2), so `città` is not in `CITTÀ`; the
/// whole words of Gmail never are.
bool ruleMatches(RuleContent rule, Message message, {required bool wholeWords, bool asciiCase = false}) {
  final fold = asciiCase ? _asciiLower : _lower;
  final to = [...message.to, ...message.cc].map((r) => parseMailbox(r).address);
  return rule.conditions.isNotEmpty &&
      (rule.from.isEmpty || _says(fold(rule.from), fold(parseMailbox(message.from).address))) &&
      (rule.to.isEmpty || to.any((a) => _says(fold(rule.to), fold(a)))) &&
      (rule.subject.isEmpty ||
          (wholeWords
              ? _hasPhrase(message.subject, rule.subject)
              : fold(message.subject).contains(fold(rule.subject)))) &&
      (!rule.hasAttachment || message.hasAttachments == true);
}

String _lower(String text) => text.toLowerCase();

String _asciiLower(String text) => text.replaceAllMapped(RegExp('[A-Z]+'), (m) => m[0]!.toLowerCase());

final _word = RegExp(r'[\p{L}\p{M}\p{N}]+', unicode: true);

/// Whether [text] has the words of [phrase], whole and in a row; a [phrase] without words is in none.
bool _hasPhrase(String text, String phrase) {
  String words(String s) => [for (final m in _word.allMatches(s.toLowerCase())) m[0]!].join(' ');
  final wanted = words(phrase);
  return wanted.isNotEmpty && ' ${words(text)} '.contains(' $wanted ');
}

/// Whether [wanted], an address or a domain with or without its «@», is that of [address], both folded. Without it, a
/// domain takes its subdomains too.
bool _says(String wanted, String address) {
  if (wanted.startsWith('@')) return address.endsWith(wanted);
  return wanted.contains('@') ? address == wanted : address.endsWith('@$wanted') || address.endsWith('.$wanted');
}
