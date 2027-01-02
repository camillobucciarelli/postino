import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:postino/core/data/sieve/sieve_commands.dart';
import 'package:postino/core/data/sieve/sieve_rule_codec.dart';
import 'package:postino/core/data/sieve/sieve_script.dart';
import 'package:postino/core/domain/rules/rule_content.dart';

void main() {
  SieveRule rule(String id, RuleContent content, [String? folder]) =>
      (id: id, content: SieveRuleCodec.kept(content), folder: folder);
  final rules = [
    rule('1', RuleContent(from: 'Acme.com', hasAttachment: true, labelId: 'cartella:Città', star: true), 'Città'),
    rule('2', RuleContent(from: 'a@b.it', to: '@c.it', subject: 'x', markRead: true)),
    rule('3', RuleContent(subject: 'y', delete: true), 'Trash'),
  ];

  const part =
      'if allof (not header :mime :type :is "Content-Type" "multipart", '
      'anyof (header :mime :type :is "Content-Disposition" "attachment", '
      'allof (not exists :mime "Content-ID", '
      'anyof (header :mime :param "filename" :matches "Content-Disposition" "?*", '
      'allof (not header :mime :param "filename" :matches "Content-Disposition" "*", '
      'header :mime :param "name" :matches "Content-Type" "?*")))))';

  test('what is written: every flag first, then the folders, and only the extensions used', () {
    expect(utf8.decode(SieveScript.encode(rules)!).split('\r\n'), [
      '# Postino 1: queste Regole si modificano in Postino.',
      'require ["fileinto", "foreverypart", "imap4flags", "mime"];',
      '',
      '# regola {"id":"1","from":"@acme.com","attachment":true,"label":"cartella:Città","star":true,"folder":"Città"}',
      'if address :domain :is "From" "acme.com" { foreverypart { $part { addflag ["\\\\Flagged"]; break; } } }',
      '',
      '# regola {"id":"2","from":"a@b.it","to":"@c.it","subject":"x","read":true}',
      'if allof (address :all :is "From" "a@b.it", address :domain :is ["To", "Cc"] "c.it", '
          r'header :contains "Subject" "x") { addflag ["\\Seen"]; }',
      '',
      '# regola {"id":"3","subject":"y","delete":true,"folder":"Trash"}',
      '',
      'if address :domain :is "From" "acme.com" { foreverypart { $part { fileinto "Città"; break; } } }',
      'if header :contains "Subject" "y" { fileinto "Trash"; }',
      '',
    ]);
    expect(utf8.decode(SieveScript.encode([rules[2]])!), contains('require ["fileinto"];'));
    final alone = utf8.decode(SieveScript.encode([rule('1', RuleContent(hasAttachment: true, star: true))])!);
    expect(alone, endsWith('\r\nforeverypart { $part { addflag ["\\\\Flagged"]; break; } }\r\n\r\n'));
    expect(utf8.decode(SieveScript.encode([])!), isNot(contains('require')));
  });

  test('read back the same, with the line breaks of the server too', () {
    for (final list in [rules, rules.sublist(1), <SieveRule>[]]) {
      final script = SieveScript.encode(list)!;
      expect(SieveScript.decode(script), list);
      expect(SieveScript.decode(utf8.encode(utf8.decode(script).replaceAll('\r\n', '\n').trimRight())), list);
    }
  });

  test('no text gets out of its string', () {
    for (final text in [
      r'\',
      '"',
      r'\"; stop; #',
      '*/ } keep;',
      r'${hex:41}',
      'text:',
      '.',
      '# regola {}',
      'è 😀',
      r'a\',
    ]) {
      final list = [rule('1', RuleContent(subject: text, labelId: 'cartella:$text'), text)];
      final script = SieveScript.encode(list)!;
      expect(SieveScript.decode(script), list, reason: text);
      final commands = sieveCommands(latin1.decode(script))!;
      expect([for (final c in commands) c.name], ['require', 'if'], reason: text);
      expect(latin1.encode(commands.last.strings.last), utf8.encode(text), reason: text);
    }
  });

  test('what would not read back is not written', () {
    expect(SieveScript.encode([rule('1', RuleContent(subject: 'a'), 'x\n# regola {}')]), isNull);
    expect(SieveScript.encode([rule('1', RuleContent(subject: 'a', star: true), 'x\ud800')]), isNull);
  });

  test('a script changed elsewhere is not read', () {
    final text = utf8.decode(SieveScript.encode(rules)!);
    for (final changed in [
      '$text\r\nkeep;',
      text.replaceFirst('acme.com"', 'acme.org"'),
      text.replaceFirst('# Postino 1', '# Postino 2'),
      text.replaceFirst('"id":"1"', '"id":"1","new":true'),
      text.replaceFirst('"id":"1"', '"id":1'),
      '',
      'keep;',
    ]) {
      expect(SieveScript.decode(utf8.encode(changed)), isNull, reason: changed);
    }
    expect(SieveScript.decode(Uint8List.fromList([0xff])), isNull);
  });

  test('as the server gives a content back', () {
    final kept = SieveRuleCodec.kept(RuleContent(from: 'ACME.com', to: 'A@b.It', labelId: 'x', archive: true));
    expect(kept, RuleContent(from: '@acme.com', to: 'a@b.it', labelId: 'x'));
    expect(SieveRuleCodec.kept(kept), kept);
    // The server tells these apart: in lower case the Regola would never match.
    expect(SieveRuleCodec.kept(RuleContent(from: 'ADÀ@X.it')).from, 'adÀ@x.it');
  });
}
