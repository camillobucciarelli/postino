/// Whether [host], typed by the user, can be the name of a server: neither blank, nor a page address, nor with a space.
bool isServerHost(String host) => host.isNotEmpty && !host.contains(RegExp(r'[\s/]'));

/// The TCP port in [text], typed by the user; null when it is not one.
int? serverPortOf(String text) => switch (int.tryParse(text.trim())) {
  final port? when port >= 1 && port <= 65535 => port,
  _ => null,
};
