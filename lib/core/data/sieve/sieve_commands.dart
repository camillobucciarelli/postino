/// A command of a Sieve script at its top level: where it starts and ends (its `;` or `}` included), its `name` and
/// `tags` in lower case, and the `strings` of its arguments.
typedef SieveCommand = ({int start, int end, String name, List<String> tags, List<String> strings});

/// What Postino reads of a script it did not write: the top-level `commands`, in order, and the `words` outside strings
/// and comments at any depth, in lower case.
typedef SieveOutline = ({List<SieveCommand> commands, Set<String> words});

/// A UTF-8 byte order mark, read one byte to a character as the scripts are here.
const sieveBom = '\u00ef\u00bb\u00bf';

final _blank = RegExp(r'[ \t\r\n]+|#[^\n]*|/\*[\s\S]*?\*/');
final _quoted = RegExp(r'"([^"\\]*(?:\\[\s\S][^"\\]*)*)"');
// The text ends at a line that is only a dot; a comment may follow `text:` on its line.
final _multiline = RegExp(r'text:[ \t]*(?:#[^\n]*)?\r?\n([\s\S]*?)(?<=\n)\.(?:\r?\n|$)', caseSensitive: false);
final _word = RegExp(':?[a-z0-9_]+', caseSensitive: false);

/// The outline of [script], or null if it is not well formed: then nothing can be safely added to it. Only the tokens of
/// RFC 5228 8.1 are read, no extension is known here. A `\n` alone ends a line too, as servers accept it.
SieveOutline? sieveOutline(String script) {
  final commands = <SieveCommand>[];
  final words = <String>{};
  final open = <String>[];
  int? start;
  var name = '';
  var tags = <String>[];
  var strings = <String>[];
  void end(int at) {
    commands.add((start: start!, end: at, name: name, tags: tags, strings: strings));
    start = null;
    (tags, strings) = (<String>[], <String>[]);
  }

  var i = script.startsWith(sieveBom) ? sieveBom.length : 0;
  while (i < script.length) {
    if (_blank.matchAsPrefix(script, i) case final blank?) {
      i = blank.end;
      continue;
    }
    // `text:` before a word: the one prefix they share.
    if (_multiline.matchAsPrefix(script, i) ?? _quoted.matchAsPrefix(script, i) case final text?) {
      if (start == null) return null;
      strings.add(text[1]!.replaceAllMapped(RegExp(r'\\([\s\S])'), (m) => m[1]!));
      i = text.end;
      continue;
    }
    if (_word.matchAsPrefix(script, i) case final word?) {
      final text = word[0]!.toLowerCase();
      if (start == null) {
        if (text.startsWith(':')) return null;
        (start, name) = (i, text);
      } else if (open.isEmpty && text.startsWith(':')) {
        tags.add(text);
      }
      words.add(text);
      i = word.end;
      continue;
    }
    final c = script[i++];
    if (start == null) return null;
    switch (c) {
      case '(' || '[' || '{':
        open.add(c);
      case ')' || ']' || '}':
        if (open.isEmpty || open.removeLast() != const {')': '(', ']': '[', '}': '{'}[c]) return null;
        if (c == '}' && open.isEmpty) end(i);
      case ';':
        if (open.isEmpty) {
          end(i);
        } else if (open.last != '{') {
          return null;
        }
      case ',':
        break;
      default:
        return null;
    }
  }
  return start == null ? (commands: commands, words: words) : null;
}
