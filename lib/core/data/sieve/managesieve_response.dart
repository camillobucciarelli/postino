import 'dart:convert';
import 'dart:typed_data';

import 'managesieve_exception.dart';
import 'managesieve_wire.dart';

/// A piece of a response line: a string, or a bare word or parenthesis.
sealed class const ManageSieveToken();

/// A quoted or literal string, its bytes as the server sent them: a script must come back the same.
final class const SieveText(final Uint8List bytes) extends ManageSieveToken {
  String get text => utf8.decode(bytes);
}

/// A word (`OK`, `ACTIVE`, `QUOTA/MAXSIZE`) or a parenthesis, in upper case.
final class const SieveAtom(final String name) extends ManageSieveToken;

/// How a response ends.
enum ManageSieveStatus() {
  ok,
  no,
  bye,
}

/// A whole response: its data [lines], then the [status] and the response [code] without details, if any. The text for
/// people is dropped: it may quote a script.
class const ManageSieveResponse(
  final List<List<ManageSieveToken>> lines,
  final ManageSieveStatus status,
  final String? code,
) {
  /// Reads the next response of [wire].
  static Future<ManageSieveResponse> read(ManageSieveWire wire) async {
    wire.begin();
    final lines = <List<ManageSieveToken>>[];
    while (true) {
      final line = await _line(wire);
      if (line case [SieveAtom(:final name), ...final rest]) {
        final status = ManageSieveStatus.values.where((s) => s.name.toUpperCase() == name).firstOrNull;
        if (status == null) throw const ManageSieveException(ManageSieveError.protocol);
        return ManageSieveResponse(lines, status, switch (rest) {
          // `QUOTA/MAXSIZE` is a `QUOTA` (RFC 5804 1.3).
          [SieveAtom(name: '('), SieveAtom(name: final code), ...] => code.split('/').first,
          _ => null,
        });
      }
      if (line.isNotEmpty) lines.add(line);
    }
  }

  /// One line, its literals included: `{n}` ends a piece of line, and n bytes follow.
  static Future<List<ManageSieveToken>> _line(ManageSieveWire wire) async {
    final tokens = <ManageSieveToken>[];
    while (true) {
      final literal = _tokenize(await wire.line(), tokens);
      if (literal == null) return tokens;
      tokens.add(SieveText(await wire.block(literal)));
    }
  }

  /// Adds the tokens of [piece] to [out]; the size of the literal it ends with, if any.
  static int? _tokenize(Uint8List piece, List<ManageSieveToken> out) {
    var i = 0;
    while (i < piece.length) {
      switch (piece[i]) {
        case 0x20 || 0x09:
          i++;
        case 0x22:
          final text = BytesBuilder();
          for (i++; ; i++) {
            if (i < piece.length && piece[i] == 0x22) break;
            if (i < piece.length && piece[i] == 0x5c) i++;
            if (i >= piece.length) throw const ManageSieveException(ManageSieveError.protocol);
            text.addByte(piece[i]);
          }
          i++;
          out.add(SieveText(text.takeBytes()));
        case 0x7b:
          final size = RegExp(r'^\{(\d{1,10})\+?\}$').firstMatch(latin1.decode(Uint8List.sublistView(piece, i)));
          if (size == null) throw const ManageSieveException(ManageSieveError.protocol);
          return int.parse(size[1]!);
        case 0x28 || 0x29:
          out.add(SieveAtom(String.fromCharCode(piece[i++])));
        default:
          final start = i;
          while (i < piece.length && !const {0x20, 0x09, 0x22, 0x28, 0x29, 0x7b}.contains(piece[i])) {
            i++;
          }
          out.add(SieveAtom(latin1.decode(Uint8List.sublistView(piece, start, i)).toUpperCase()));
      }
    }
    return null;
  }
}
