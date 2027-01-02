import 'dart:convert';
import 'dart:typed_data';

import 'sieve_commands.dart';

/// The call to the script of Postino inside a script of someone else: the only thing Postino ever adds there (ADR 0010).
/// The scripts are bytes read one to one, so that all the rest stays as it is, whatever its encoding.
abstract final class SieveInclude() {
  /// The name of the script with the Regole of Postino.
  static const script = 'postino';

  static const _include = 'include :personal :optional "$script";';
  static const _require = 'require ["include"]; ';

  /// Whether [foreign] runs the script of Postino: an `include` at its top level, wherever the user moved it.
  static bool isIn(Uint8List foreign) => _own(sieveOutline(latin1.decode(foreign))) != null;

  /// Whether [foreign] does anything of its own, beyond running Postino's. One that cannot be read counts.
  static bool hasOthers(Uint8List foreign) {
    final outline = sieveOutline(latin1.decode(foreign));
    final own = _own(outline);
    return outline == null || outline.commands.any((c) => c.name != 'require' && c != own);
  }

  /// [foreign] with the call, after every `require` (none may follow another command) and before the other commands: a
  /// `stop` of theirs would skip it. Null when [foreign] is not well formed.
  static Uint8List? addTo(Uint8List foreign) {
    final text = latin1.decode(foreign);
    final outline = sieveOutline(text);
    if (outline == null) return null;
    final requires = outline.commands.takeWhile((c) => c.name == 'require').toList();
    final call = requires.any((c) => c.strings.contains('include')) ? _include : '$_require$_include';
    final eol = text.contains('\n') && !text.contains('\r\n') ? '\n' : '\r\n';
    if (requires.isEmpty) return _insert(text, text.startsWith(sieveBom) ? sieveBom.length : 0, '$call$eol');
    final after = requires.last.end;
    // On a line of its own, unless something else follows the `require` on the same line.
    final rest = RegExp(r'[ \t]*(?:#[^\n]*)?\n').matchAsPrefix(text.replaceAll('\r\n', ' \n'), after);
    return rest == null ? _insert(text, after, ' $call') : _insert(text, rest.end, '$call$eol');
  }

  /// [foreign] without what [addTo] put there, which gives back the bytes of before; null if it is not there as written.
  static Uint8List? removeFrom(Uint8List foreign) {
    final text = latin1.decode(foreign);
    final own = _own(sieveOutline(text));
    if (own == null || text.substring(own.start, own.end) != _include) return null;
    final withRequire = own.start - _require.length;
    if (withRequire >= 0 && text.startsWith(_require, withRequire)) {
      final without = _cut(text, withRequire, own.end);
      // The `require` stays if the user has come to need it.
      final needed = sieveOutline(without)?.words.intersection(const {'include', 'global', 'return'});
      if (needed != null && needed.isEmpty) return latin1.encode(without);
    }
    return latin1.encode(_cut(text, own.start, own.end));
  }

  /// [text] without [start]-[end], and without its line break, or the space before it on a line of others.
  static String _cut(String text, int start, int end) {
    final before = text.substring(0, start);
    final ownLine = before.isEmpty || before == sieveBom || before.endsWith('\n');
    final lineBreak = RegExp(r'\r?\n').matchAsPrefix(text, end);
    if (ownLine && lineBreak != null) return '$before${text.substring(lineBreak.end)}';
    return '${before.endsWith(' ') ? before.substring(0, start - 1) : before}${text.substring(end)}';
  }

  static SieveCommand? _own(SieveOutline? outline) => outline?.commands
      .where(
        (c) => c.name == 'include' && c.strings.length == 1 && c.strings.first == script && !c.tags.contains(':global'),
      )
      .firstOrNull;

  static Uint8List _insert(String text, int at, String added) =>
      latin1.encode('${text.substring(0, at)}$added${text.substring(at)}');
}
