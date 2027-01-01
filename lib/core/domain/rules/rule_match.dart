import '../mailbox.dart';
import '../message.dart';
import 'rule_content.dart';

/// Whether the conditions of [rule] hold for [message], as the Provider reads them. A Regola with none matches nothing.
bool ruleMatches(RuleContent rule, Message message) {
  final to = [...message.to, ...message.cc].map((r) => parseMailbox(r).address);
  return rule.conditions.isNotEmpty &&
      (rule.from.isEmpty || _says(rule.from, parseMailbox(message.from).address)) &&
      (rule.to.isEmpty || to.any((a) => _says(rule.to, a))) &&
      message.subject.toLowerCase().contains(rule.subject.toLowerCase()) &&
      (!rule.hasAttachment || message.hasAttachments == true);
}

/// Whether [wanted], an address or a domain with or without its «@», is that of [address]. Without it, a domain takes
/// its subdomains too.
bool _says(String wanted, String address) {
  final (w, a) = (wanted.toLowerCase(), address.toLowerCase());
  if (w.startsWith('@')) return a.endsWith(w);
  return w.contains('@') ? a == w : a.endsWith('@$w') || a.endsWith('.$w');
}
