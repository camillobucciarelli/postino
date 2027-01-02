import 'dart:async';
import 'dart:io';
import 'dart:typed_data';

import 'managesieve_exception.dart';

/// Turns the connected [RawSocket] to `host`, with the subscription to its events, into an encrypted one; tests without a
/// certificate swap it.
typedef SieveUpgrade = Future<RawSocket> Function(
  RawSocket socket,
  StreamSubscription<RawSocketEvent> events,
  String host,
);

/// The bytes to and from a ManageSieve server: lines and counted blocks, each response within [maxResponse]. One
/// reader at a time. On raw sockets: a [Socket] given to [SecureSocket.secure] can no longer be closed, so a server that
/// never ends the handshake would keep the connection.
class ManageSieveWire(final RawSocket _clear) {
  this {
    _listen();
  }

  /// The most bytes one response may take: servers cap a script at about 1 MB.
  static const maxResponse = 4 << 20;

  /// The longest line without its literals: a quoted string is at most 1024 bytes.
  static const maxLine = 64 << 10;

  /// The connection in use: [_clear], then the encrypted one over it.
  late RawSocket _socket = _clear;
  // Ends with its socket.
  // ignore: cancel_subscriptions
  late StreamSubscription<RawSocketEvent> _events;
  var _unsent = Uint8List(0);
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
    _unsent = Uint8List.fromList([..._unsent, ...bytes]);
    _send();
  }

  /// Encrypts the connection with [upgrade]. Bytes that came before it are an attempt to slip in answers from outside the
  /// encryption: the connection is not used.
  Future<void> encrypt(SieveUpgrade upgrade, String host) async {
    if (_data.isNotEmpty) throw const ManageSieveException(ManageSieveError.protocol);
    final encrypted = await upgrade(_clear, _events, host);
    if (_closed) {
      // Closed while the handshake went on: nobody else knows this connection.
      unawaited(encrypted.close());
      throw const ManageSieveException(ManageSieveError.lost);
    }
    _socket = encrypted;
    _listen();
  }

  /// Ends the connection, even in the middle of a handshake or with a server that no longer reads.
  void close() {
    _end();
    unawaited(_socket.close());
    unawaited(_clear.close());
  }

  void _listen() => _events = _socket.listen(_on, onError: (Object _) => _end(), onDone: _end);

  void _on(RawSocketEvent event) {
    switch (event) {
      case RawSocketEvent.read:
        final bytes = _socket.read();
        if (bytes == null) return;
        // A server that sends without being asked must not fill the memory.
        if (_data.length + bytes.length > maxResponse + maxLine) return close();
        _data = Uint8List(_data.length + bytes.length)
          ..setAll(0, _data)
          ..setAll(_data.length, bytes);
        _wake();
      case RawSocketEvent.write:
        _send();
      case RawSocketEvent.readClosed:
      case RawSocketEvent.closed:
        _end();
    }
  }

  /// Sends what the socket takes now; it says when it takes more.
  void _send() {
    if (_closed || _unsent.isEmpty) return;
    _unsent = Uint8List.sublistView(_unsent, _socket.write(_unsent));
    if (_unsent.isNotEmpty) _socket.writeEventsEnabled = true;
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
