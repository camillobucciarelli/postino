import 'package:flutter/foundation.dart';
import 'package:injectable/injectable.dart';

import '../../domain/result.dart';
import '../../domain/settings_backend.dart';
import '../../domain/settings_document.dart';
import '../../domain/settings_entry.dart';
import '../../domain/settings_file_control.dart';
import '../../domain/settings_merge.dart';
import '../../domain/synced_settings.dart';
import '../postino_database.dart';
import 'settings_backend_factory.dart';

/// The Impostazioni di Postino out to a file in clear and back (#143): the document of the sync (ADR 0016) without the
/// voci of credentials, in either direction. What an import brings waits to be uploaded like a change made here, so
/// with «Sincronizza su…» on it reaches the other devices; the Accounts follow through the `AccountsSettingsMirror`.
@LazySingleton(as: SettingsFileControl)
class SettingsFileExchange(
  final PostinoDatabase _db, {
  @ignoreParam final SettingsBackend Function() _backend = settingsFileBackend,
}) implements SettingsFileControl {
  @override
  Future<Result<void>> exportFile() async {
    try {
      return await _backend().write(encodeSettings((await _entries()).values));
    } on Object catch (e, s) {
      return Err(UnexpectedFailure(e, s));
    }
  }

  @override
  Future<Result<int>> importFile() async {
    try {
      final String text;
      switch (await _backend().read()) {
        case Err(:final failure):
          return Err(failure);
        case Ok(:final value):
          text = value.single;
      }
      switch (decodeSettings(text)) {
        case Err(:final failure):
          return Err(failure);
        case Ok(value: final doc):
          // Never «already up to date» for a file nothing could be read of.
          if (doc.entries.isEmpty && doc.skipped > 0) {
            return const Err(UnexpectedFailure('no readable voce'));
          }
          final local = await _entries();
          final won = [
            for (final e in wonSettings(local, mergeSettings(local, doc.entries)))
              if (_inFile(e.key) && !_removesUndated(e, local)) e,
          ];
          await _db.postinoSettingsDao.applyRemote(won, dirty: true);
          return Ok(won.length);
      }
    } on Object catch (e, s) {
      debugPrint('[settings] import failed: ${e.runtimeType}');
      return Err(UnexpectedFailure(e, s));
    }
  }

  /// The voci here that go in the file, tombstones included.
  Future<Map<String, SettingsEntry>> _entries() async => {
    for (final e in await _db.postinoSettingsDao.entries())
      if (_inFile(e.key)) e.key: e,
  };

  /// Whether [e] is the tombstone of an Account connected here with the sync off, whose voce has no date (updatedAt 0,
  /// ADR 0016): the removal may well be older than the connection, and taking it would delete the Account's mail,
  /// Bozze and credentials. The Account stays.
  static bool _removesUndated(SettingsEntry e, Map<String, SettingsEntry> local) {
    if (!e.deleted) return false;
    final prefix = accountSettingPrefixes.where(e.key.startsWith).firstOrNull;
    if (prefix == null) return false;
    final account = local['$accountsSettingPrefix${e.key.substring(prefix.length)}'];
    return account != null && !account.deleted && account.updatedAt == 0;
  }

  /// Never a credential: the file is in clear, and here their voci only hold fingerprints.
  static bool _inFile(String key) => isSyncedSetting(key) && !key.startsWith(credentialsSettingPrefix);
}
