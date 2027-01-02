import 'dart:async';
import 'dart:io';
import 'dart:typed_data';

import 'managesieve_exception.dart';

/// Turns the connected [Socket] to `host` into an encrypted one; tests without a certificate swap it.
typedef SieveUpgrade = Future<Socket> Function(Socket socket, String host);

/// The bytes to and from a ManageSieve server: lines and counted blocks, each response within [maxResponse]. One
/// reader at a time.
class ManageSieveWire(var Socket _socket) {
  this {
    _listen();
  }

  /// The most bytes one response may take: servers cap a script at about 1 MB.
  static const maxResponse = 4 << 20;

  /// The longest line without its literals: a quoted string is at most 1024 bytes.
  static const maxLine = 64 << 10;

  late StreamSubscription<Uint8List> _events;
  var _data = Uint8List(0);
  var _taken = 0;
  var _closed = false;
  Completer<void>? _waiting;

  /// Starts to count a new response.
  void begin() => _taken = 0;

  /// The next line, without its line break.
  Future<Uint8List> line() async {
    while (true) {
      final end = _data.indexOf(10);
      if (end > maxLine || end < 0 && _data.length > maxLine) {
        throw const ManageSieveException(ManageSieveError.protocol);
      }
      if (end >= 0) {
        final line = _take(end + 1);
        return Uint8List.sublistView(line, 0, end > 0 && line[end - 1] == 13 ? end - 1 : end);
      }
      await _more();
    }
  }

  /// The next [count] bytes.
  Future<Uint8List> block(int count) async {
    if (_taken + count > maxResponse) throw const ManageSieveException(ManageSieveError.protocol);
    while (_data.length < count) {
      await _more();
    }
    return _take(count);
  }

  void write(List<int> bytes) {
    if (_closed) throw const ManageSieveException(ManageSieveError.lost);
    _socket.add(bytes);
  }

  /// Encrypts the connection with [upgrade]. Bytes that came before it are an attempt to slip in answers from outside the
  /// encryption: the connection is not used.
  Future<void> encrypt(SieveUpgrade upgrade, String host) async {
    if (_data.isNotEmpty) throw const ManageSieveException(ManageSieveError.protocol);
    _events.pause();
    _socket = await upgrade(_socket, host);
    _listen();
  }

  void close() {
    _end();
    _socket.destroy();
  }

  void _listen() {
    _events = _socket.listen(
      (bytes) {
        // A server that sends without being asked must not fill the memory.
        if (_data.length + bytes.length > maxResponse + maxLine) return close();
        _data = Uint8List(_data.length + bytes.length)
          ..setAll(0, _data)
          ..setAll(_data.length, bytes);
        _wake();
      },
      onError: (Object _) => _end(),
      onDone: _end,
    );
    // A write on a dropped connection fails here: the reader says so.
    unawaited(_socket.done.then<void>((_) {}, onError: (Object _) => _end()));
  }

  Uint8List _take(int count) {
    _taken += count;
    if (_taken > maxResponse) throw const ManageSieveException(ManageSieveError.protocol);
    final taken = Uint8List.sublistView(_data, 0, count);
    _data = Uint8List.sublistView(_data, count);
    return taken;
  }

  Future<void> _more() {
    if (_closed) throw const ManageSieveException(ManageSieveError.lost);
    return (_waiting = Completer()).future;
  }

  void _end() {
    _closed = true;
    _wake();
  }

  void _wake() {
    _waiting?.complete();
    _waiting = null;
  }
}
