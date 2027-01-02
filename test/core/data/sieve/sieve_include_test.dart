import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:postino/core/data/sieve/sieve_include.dart';

const _call = 'include :personal :optional "postino";';
const _both = 'require ["include"]; $_call';

void main() {
  Uint8List bytes(String text) => utf8.encode(text);

  // The script, where `¶` is where the call goes, and the text that goes there.
  final cases = {
    'nothing at all': ('¶', '$_both\r\n'),
    'only comments': ('¶# mio\n', '$_both\n'),
    'no require': ('¶# rule:[a]\r\nif true { stop; }\r\n', '$_both\r\n'),
    'a require on its line': ('require "fileinto";\r\n¶\r\nkeep;\r\n', '$_both\r\n'),
    'LF, two requires and a comment after': (
      'require "a";\nrequire ["b",\n "c"]; # d; è\n¶# rule:[x]\nstop;\n',
      '$_both\n',
    ),
    'include already required': ('require ["fileinto", "INCLUDE"];\r\n¶keep;', '$_both\r\n'),
    'include already required, in lower case': ('REQUIRE ["fileinto", "include"];\n¶keep;', '$_call\n'),
    'commands on the line of the require': ('require "a";¶ if true { stop; }\n', ' $_both'),
    'a bracket comment that goes on': ('require "a";¶ /* b\n c */ keep;\n', ' $_both'),
    'no line break at the end': ('require "a";¶', ' $_both'),
    'a comment at the very end': ('require "a";¶ # b', ' $_both'),
    'words that only look like commands': (
      // ignore: missing_whitespace_between_adjacent_strings, it ends a line.
      '# require "x";\n/* require "y"; */ require /* z */ "a" # "b";\n;\n¶'
          'vacation text: # c\nrequire "q";\n..\n. \n.\n;\nkeep "\\"; require \\\\";\n',
      '$_both\n',
    ),
    'a byte order mark': ('\uFEFF¶keep;\n', '$_both\n'),
  };

  for (final MapEntry(key: name, value: (text, added)) in cases.entries) {
    test('added, and nothing else changes: $name', () {
      final script = bytes(text.replaceFirst('¶', ''));
      final changed = SieveInclude.addTo(script)!;
      expect(changed, bytes(text.replaceFirst('¶', added)));
      expect(SieveInclude.isIn(script), isFalse);
      expect(SieveInclude.isIn(changed), isTrue);
    });
  }

  test('bytes that are not UTF-8 stay as they are', () {
    final script = Uint8List.fromList([...ascii.encode('# '), 0xe8, 0xa0, 0x85, 10, ...ascii.encode('keep;')]);
    final changed = SieveInclude.addTo(script)!;
    expect(changed.sublist(changed.length - script.length), script);
  });

  test('a script that is not well formed is not touched', () {
    for (final text in [
      'if true {',
      'keep "a',
      'keep; }',
      'x [(]);',
      '"a";',
      'vacation text:\nabc',
      'keep',
      '/* a',
      '¿;',
    ]) {
      expect(SieveInclude.addTo(bytes(text)), isNull, reason: text);
      expect(SieveInclude.isIn(bytes(text)), isFalse, reason: text);
      expect(SieveInclude.hasOthers(bytes(text)), isTrue, reason: text);
    }
  });

  test('the call counts wherever it is at the top level, not in a comment, a block or for another script', () {
    bool isIn(String text) => SieveInclude.isIn(bytes(text));
    expect(isIn('require "include";\nkeep;\nInclude "postino";'), isTrue);
    expect(isIn('# $_call\n/* $_call */'), isFalse);
    expect(isIn('if true { $_call }'), isFalse);
    expect(isIn('include :personal "postino2";'), isFalse);
    expect(isIn('include :global "postino";'), isFalse);
    // Never reached: the user's commands end the script before it.
    expect(isIn('require "include";\nstop;\n$_call'), isFalse);
    expect(isIn('require "include";\nreturn;\n$_call'), isFalse);
    expect(isIn('require "include";\nif true { stop; }\n$_call'), isTrue);
    final repaired = SieveInclude.addTo(bytes('require "include";\nstop;\n$_call\n'))!;
    expect(utf8.decode(repaired), 'require "include";\n$_call\nstop;\n$_call\n');
    expect(SieveInclude.isIn(repaired), isTrue);
  });

  test('a script that only calls Postino does nothing of its own', () {
    expect(SieveInclude.hasOthers(bytes('# x\n$_both\n')), isFalse);
    expect(SieveInclude.hasOthers(bytes('$_both\nkeep;')), isTrue);
  });

  test('a large script is read at once', () {
    // Read again from the start at each token, it would not end within the time of a test.
    final big = bytes('require "fileinto";\n${'if header "a" "${'b' * 2000}" { fileinto "c"; }\n' * 400}');
    expect(SieveInclude.isIn(SieveInclude.addTo(big)!), isTrue);
  });
}
