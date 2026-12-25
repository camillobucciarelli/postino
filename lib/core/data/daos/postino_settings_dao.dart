import 'dart:math';

import 'package:drift/drift.dart';

import '../../domain/settings_entry.dart';
import '../../domain/synced_settings.dart';
import '../postino_database.dart';
import '../tables/postino_settings_table.dart';

part 'postino_settings_dao.g.dart';

@DriftAccessor(tables: [PostinoSettings])
class PostinoSettingsDao(super.attachedDatabase)
    extends DatabaseAccessor<PostinoDatabase>
    with _$PostinoSettingsDaoMixin {
  /// The value of [key] now, then each time it changes; null while missing or removed.
  Stream<String?> watch(String key) => _live(key).map((r) => r.value).watchSingleOrNull();

  Future<String?> read(String key) async => (await _live(key).getSingleOrNull())?.value;

  /// The row of [key] now, then each time it changes; null while missing or removed.
  Stream<PostinoSettingRow?> watchRow(String key) => _live(key).watchSingleOrNull();

  /// The row of [key]; null when missing or removed.
  Future<PostinoSettingRow?> readRow(String key) => _live(key).getSingleOrNull();

  /// The voce [key], tombstone included; null when it has no row.
  Future<SettingsEntry?> entry(String key) async => switch (await _row(key)) {
    final r? => _entry(r),
    null => null,
  };

  /// The live voci whose key starts with [prefix], now and after each change.
  Stream<List<PostinoSettingRow>> watchPrefix(String prefix) =>
      (_prefix(prefix)..where((t) => t.deleted.not())).watch();

  /// Writes the voce here, to upload; a null [value] writes a tombstone instead of deleting the row.
  /// Stamped [at], or just after the copy it replaces if that is later (a clock behind, a remote copy ahead):
  /// a local write always wins over what it replaces.
  Future<void> write(String key, String? value, {required DateTime at}) => transaction(() async {
    final old = await _row(key);
    await into(postinoSettings).insertOnConflictUpdate(
      PostinoSettingsCompanion.insert(
        key: key,
        value: Value(value),
        updatedAt: max(at.millisecondsSinceEpoch, (old?.updatedAt ?? -1) + 1),
        deviceId: await attachedDatabase.deviceSettingsDao.deviceId(),
        deleted: Value(value == null),
        dirty: true,
      ),
    );
  });

  /// Writes [value] as a voce written before the sync (ADR 0016): to upload, but older than any copy elsewhere
  /// (updatedAt 0, no device), so a synced copy wins over it. Only when [key] has no row here, tombstone included:
  /// false, and nothing written, otherwise.
  Future<bool> writeBeforeSync(String key, String value) => transaction(() async {
    if (await _row(key) != null) return false;
    await into(
      postinoSettings,
    ).insert(PostinoSettingsCompanion.insert(key: key, value: Value(value), updatedAt: 0, deviceId: '', dirty: true));
    return true;
  });

  /// Tombstones for every synced voce of [accountId], present here or not: the removal reaches every device. Its
  /// OAuth voci, one per client, and its momenti di ritorno (#443) are those here; one not here yet goes as a
  /// tombstone with the next file written.
  Future<void> tombstoneAccount(String accountId, {required DateTime at}) => transaction(() async {
    final clients = [
      for (final r in await readPrefixWithTombstones('${credentialsKey(accountId)}/'))
        if (!r.deleted) r.key,
    ];
    final snoozes = [
      for (final r in await readPrefixWithTombstones('$snoozeSettingPrefix$accountId/'))
        if (!r.deleted) r.key,
    ];
    for (final key in [...accountSettingKeys(accountId), ...clients, ...snoozes]) {
      await write(key, null, at: at);
    }
  });

  /// Makes every removal of an Account here older than any copy elsewhere, and not to upload: a device that takes the
  /// Accounts from the file (ADR 0026) must not remove them from it, and from every other device. The rows stay, so an
  /// Account connected again by hand is still stamped after its removal ([writeBeforeSync]).
  Future<void> yieldAccountTombstones() => transaction(() async {
    for (final prefix in [...accountSettingPrefixes, snoozeSettingPrefix, credentialsSettingPrefix]) {
      await (update(postinoSettings)..where((t) => t.key.like('$prefix%') & t.deleted)).write(
        const PostinoSettingsCompanion(updatedAt: Value(0), deviceId: Value(''), dirty: Value(false)),
      );
    }
  });

  /// The rows whose key starts with [prefix], tombstones included, now and after each change.
  Stream<List<PostinoSettingRow>> watchPrefixWithTombstones(String prefix) => _prefix(prefix).watch();

  /// The rows whose key starts with [prefix], tombstones included.
  Future<List<PostinoSettingRow>> readPrefixWithTombstones(String prefix) => _prefix(prefix).get();

  /// Every voce, tombstones included.
  Future<List<SettingsEntry>> entries() async => [for (final r in await select(postinoSettings).get()) _entry(r)];

  /// How many voci wait to be uploaded, now and after each change.
  Stream<int> watchDirty() {
    final n = postinoSettings.key.count();
    return (selectOnly(postinoSettings)
          ..addColumns([n])
          ..where(postinoSettings.dirty))
        .map((r) => r.read(n)!)
        .watchSingle();
  }

  /// Takes the copies from elsewhere that win over the one here, as already uploaded, or still to upload with [dirty]
  /// (an imported file, #143). Checked again here, so a local write that came meanwhile is never overwritten.
  Future<void> applyRemote(Iterable<SettingsEntry> remote, {bool dirty = false}) => transaction(() async {
    for (final e in remote) {
      final old = await _row(e.key);
      // An exact tie goes to the remote copy (see mergeSettings).
      if (old != null && _entry(old).winsOver(e)) continue;
      await into(postinoSettings).insertOnConflictUpdate(
        PostinoSettingsCompanion.insert(
          key: e.key,
          value: Value(e.value),
          updatedAt: e.updatedAt,
          deviceId: e.deviceId,
          deleted: Value(e.deleted),
          dirty: dirty,
        ),
      );
    }
  });

  /// The [uploaded] copies are in the file: clean, unless written again since.
  Future<void> markClean(Iterable<SettingsEntry> uploaded) => transaction(() async {
    for (final e in uploaded) {
      await (update(postinoSettings)
            ..where((t) => t.key.equals(e.key) & t.updatedAt.equals(e.updatedAt) & t.deviceId.equals(e.deviceId)))
          .write(const PostinoSettingsCompanion(dirty: Value(false)));
    }
  });

  SimpleSelectStatement<$PostinoSettingsTable, PostinoSettingRow> _live(String key) =>
      select(postinoSettings)..where((t) => t.key.equals(key) & t.deleted.not());

  // ponytail: substr, not LIKE, so a `_` or `%` in the prefix is literal.
  SimpleSelectStatement<$PostinoSettingsTable, PostinoSettingRow> _prefix(String prefix) =>
      select(postinoSettings)..where((t) => t.key.substr(1, prefix.length).equals(prefix));

  Future<PostinoSettingRow?> _row(String key) =>
      (select(postinoSettings)..where((t) => t.key.equals(key))).getSingleOrNull();

  static SettingsEntry _entry(PostinoSettingRow r) =>
      SettingsEntry(key: r.key, value: r.value, updatedAt: r.updatedAt, deviceId: r.deviceId, deleted: r.deleted);
}
