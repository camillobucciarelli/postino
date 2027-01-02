import 'dart:convert';

import '../../domain/rules/rules_server.dart';
import '../postino_database.dart';

/// The servers for the Regole that the user gave by hand, by IMAP Account (ADR 0010): on this device only, gone with the
/// Account. Apart from the credentials, which travel between the devices (ADR 0019).
class RulesServerStore(final PostinoDatabase _db) {
  static String _key(String accountId) => 'rules.server.$accountId';

  Stream<RulesServer?> watch(String accountId) => _db.deviceSettingsDao.watch(_key(accountId)).map(_decode);

  Future<RulesServer?> read(String accountId) async => _decode(await _db.deviceSettingsDao.read(_key(accountId)));

  /// Null goes back to the server of the mail. Not for an Account removed meanwhile.
  Future<void> write(String accountId, RulesServer? server) => _db.transaction(() async {
    if (!await _db.accountsDao.exists(accountId)) return;
    await _db.deviceSettingsDao.write(
      _key(accountId),
      server == null ? null : jsonEncode({'host': server.host, 'port': server.port}),
    );
  });

  Future<void> forget(String accountId) => _db.deviceSettingsDao.write(_key(accountId), null);

  /// Null, as when none was given, for a text written by another version of Postino.
  static RulesServer? _decode(String? raw) {
    if (raw == null) return null;
    try {
      final j = jsonDecode(raw) as Map<String, dynamic>;
      return RulesServer(host: j['host'] as String, port: j['port'] as int);
    } on Object {
      return null;
    }
  }
}
