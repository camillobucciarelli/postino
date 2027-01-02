import 'dart:convert';
import 'dart:typed_data';

import '../../domain/rules/rule_content.dart';
import 'sieve_rule_codec.dart';

/// The script of Postino, with all its Regole. Each has a comment that says it whole, which is what Postino reads, and
/// the Sieve that the server runs. Read back, it must be exactly what Postino writes: a script changed elsewhere, or by a
/// later Postino, is null and never written over.
///
/// To change the text written here, keep reading the old one too: else the Regole already on the servers are lost to
/// Postino.
abstract final class SieveScript() {
  static const _head = '# Postino 1: queste Regole si modificano in Postino.';
  static const _mark = '# regola ';

  /// The script that says [rules], in order; null when one of them cannot be written so that it reads back the same.
  static Uint8List? encode(List<SieveRule> rules) {
    final bytes = utf8.encode(_text(rules));
    final back = decode(bytes);
    return back != null &&
            back.length == rules.length &&
            Iterable<int>.generate(rules.length).every((i) => back[i] == rules[i])
        ? bytes
        : null;
  }

  /// The Regole of [script], or null when Postino did not write it as it is.
  static List<SieveRule>? decode(Uint8List script) {
    try {
      // Servers may change the line breaks, or the last one.
      final text = utf8.decode(script).replaceAll('\r\n', '\n').trimRight();
      final rules = [
        for (final line in text.split('\n'))
          if (line.startsWith(_mark)) _rule(jsonDecode(line.substring(_mark.length)) as Map<String, dynamic>),
      ];
      return _text(rules).replaceAll('\r\n', '\n').trimRight() == text ? rules : null;
    } on Object {
      // Not ours. The error is dropped: it may quote the script.
      return null;
    }
  }

  static String _text(List<SieveRule> rules) {
    final extensions = {for (final r in rules) ...SieveRuleCodec.extensionsOf(r.content)}.toList()..sort();
    return [
      _head,
      if (extensions.isNotEmpty) 'require [${extensions.map(SieveRuleCodec.quoted).join(', ')}];',
      // All the flags come first: `fileinto` puts on its copy those set so far, by any Regola.
      for (final r in rules) ...[
        '',
        '$_mark${jsonEncode(_json(r))}',
        if (SieveRuleCodec.flagsOf(r.content) case final flags?)
          'if ${SieveRuleCodec.testOf(r.content)} { addflag $flags; }',
      ],
      '',
      for (final r in rules)
        if (r.folder case final folder?)
          'if ${SieveRuleCodec.testOf(r.content)} { fileinto ${SieveRuleCodec.quoted(folder)}; }',
      '',
    ].join('\r\n');
  }

  static Map<String, Object> _json(SieveRule r) {
    final c = r.content;
    return {
      'id': r.id,
      if (c.from.isNotEmpty) 'from': c.from,
      if (c.to.isNotEmpty) 'to': c.to,
      if (c.subject.isNotEmpty) 'subject': c.subject,
      if (c.hasAttachment) 'attachment': true,
      'label': ?c.labelId,
      if (c.archive) 'archive': true,
      if (c.star) 'star': true,
      if (c.markRead) 'read': true,
      if (c.delete) 'delete': true,
      'folder': ?r.folder,
    };
  }

  static SieveRule _rule(Map<String, dynamic> j) => (
    id: j['id'] as String,
    content: RuleContent(
      from: j['from'] as String? ?? '',
      to: j['to'] as String? ?? '',
      subject: j['subject'] as String? ?? '',
      hasAttachment: j['attachment'] == true,
      labelId: j['label'] as String?,
      archive: j['archive'] == true,
      star: j['star'] == true,
      markRead: j['read'] == true,
      delete: j['delete'] == true,
    ),
    folder: j['folder'] as String?,
  );
}
