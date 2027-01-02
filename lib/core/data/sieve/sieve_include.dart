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

  /// Whether [foreign] runs the script of Postino: an `include` at its top level, wherever the user moved it, unless
  /// the script always ends before it.
  static bool isIn(Uint8List foreign) => _own(sieveCommands(latin1.decode(foreign))) != null;

  /// Whether [foreign] does anything of its own, beyond running Postino's. One that cannot be read counts.
  static bool hasOthers(Uint8List foreign) {
    final commands = sieveCommands(latin1.decode(foreign));
    final own = _own(commands);
    return commands == null || commands.any((c) => c.name != 'require' && c != own);
  }

  /// [foreign] with the call, after every `require` (none may follow another command) and before the other commands: a
  /// `stop` of theirs would skip it. Null when [foreign] is not well formed.
  static Uint8List? addTo(Uint8List foreign) {
    final text = latin1.decode(foreign);
    final commands = sieveCommands(text);
    if (commands == null) return null;
    final requires = commands.takeWhile((c) => c.name == 'require').toList();
    final call = requires.any((c) => c.strings.contains('include')) ? _include : '$_require$_include';
    final eol = text.contains('\n') && !text.contains('\r\n') ? '\n' : '\r\n';
    if (requires.isEmpty) return _insert(text, text.startsWith(sieveBom) ? sieveBom.length : 0, '$call$eol');
    final after = requires.last.end;
    // On a line of its own, unless something else follows the `require` on the same line.
    final rest = RegExp(r'[ \t]*(?:#[^\n]*)?\n').matchAsPrefix(text.replaceAll('\r\n', ' \n'), after);
    return rest == null ? _insert(text, after, ' $call') : _insert(text, rest.end, '$call$eol');
  }

  static SieveCommand? _own(List<SieveCommand>? commands) => commands
      ?.takeWhile((c) => c.name != 'stop' && c.name != 'return')
      .where(
        (c) => c.name == 'include' && c.strings.length == 1 && c.strings.first == script && !c.tags.contains(':global'),
      )
      .firstOrNull;

  static Uint8List _insert(String text, int at, String added) =>
      latin1.encode('${text.substring(0, at)}$added${text.substring(at)}');
}
