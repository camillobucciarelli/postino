import '../mailbox.dart';
import '../message.dart';
import 'rule_content.dart';

/// Whether the conditions of [rule] hold for [message], as the Provider reads them. A Regola with none matches nothing.
/// [wholeWords]: the subject must have the words of the Regola in a row (Gmail), not just its text anywhere (Outlook).
bool ruleMatches(RuleContent rule, Message message, {required bool wholeWords}) {
  final to = [...message.to, ...message.cc].map((r) => parseMailbox(r).address);
  return rule.conditions.isNotEmpty &&
      (rule.from.isEmpty || _says(rule.from, parseMailbox(message.from).address)) &&
      (rule.to.isEmpty || to.any((a) => _says(rule.to, a))) &&
      (rule.subject.isEmpty ||
          (wholeWords
              ? _hasPhrase(message.subject, rule.subject)
              : message.subject.toLowerCase().contains(rule.subject.toLowerCase()))) &&
      (!rule.hasAttachment || message.hasAttachments == true);
}

final _word = RegExp(r'[\p{L}\p{M}\p{N}]+', unicode: true);

/// Whether [text] has the words of [phrase], whole and in a row; a [phrase] without words is in none.
bool _hasPhrase(String text, String phrase) {
  String words(String s) => [for (final m in _word.allMatches(s.toLowerCase())) m[0]!].join(' ');
  final wanted = words(phrase);
  return wanted.isNotEmpty && ' ${words(text)} '.contains(' $wanted ');
}

/// Whether [wanted], an address or a domain with or without its «@», is that of [address]. Without it, a domain takes
/// its subdomains too.
bool _says(String wanted, String address) {
  final (w, a) = (wanted.toLowerCase(), address.toLowerCase());
  if (w.startsWith('@')) return a.endsWith(w);
  return w.contains('@') ? a == w : a.endsWith('@$w') || a.endsWith('.$w');
}
