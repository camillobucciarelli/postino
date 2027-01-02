import 'dart:io';

/// [count] porte libere su [host]. Tenute aperte finché ci sono tutte: chiusa subito, la stessa porta potrebbe uscire
/// due volte.
Future<List<int>> freePorts(String host, int count) async {
  final sockets = [for (var i = 0; i < count; i++) await ServerSocket.bind(host, 0)];
  final ports = [for (final s in sockets) s.port];
  for (final s in sockets) {
    await s.close();
  }
  return ports;
}
