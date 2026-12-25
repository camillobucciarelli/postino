// What activating a Spazio di sincronizzazione leaves when a write fails (#459, ADR 0026).
import 'package:flutter_test/flutter_test.dart';
import 'package:postino/core/data/accounts_lock.dart';
import 'package:postino/core/data/device_settings_store.dart';
import 'package:postino/core/data/oauth/oauth_tokens.dart';
import 'package:postino/core/data/postino_database.dart';
import 'package:postino/core/data/sync/sync_key.dart';
import 'package:postino/core/data/sync/sync_key_store.dart';
import 'package:postino/core/data/sync/sync_space_activation.dart';
import 'package:postino/core/data/sync/sync_space_migration.dart';
import 'package:postino/core/domain/result.dart';
import 'package:postino/core/domain/sync_space.dart';
import 'package:postino/main.dart';

import '../../../support/fake_settings_backend.dart';
import '../../../support/harness.dart';

const _ada = SyncSpace(SyncService.drive, 'ada@gmail.com');
final _tokens = OAuthTokens(access: 'a', refresh: 'r', expiresAt: DateTime.utc(2030));

/// A database that refuses the reference to the space.
class _Refusing(super._db) extends DeviceSettingsStore {
  @override
  Future<void> setSyncSpace(SyncSpace? space) async => throw StateError('disk full');
}

void main() {
  late Harness h;
  late PostinoDatabase db;
  late SyncKeyStore keys;
  setUp(() async {
    h = await Harness.create();
    db = getIt<PostinoDatabase>();
    keys = getIt<SyncKeyStore>();
  });

  SyncSpaceActivation activation({bool refusing = false}) => SyncSpaceActivation(
    db,
    h.keychain,
    keys,
    refusing ? _Refusing(db) : DeviceSettingsStore(db),
    getIt<AccountsLock>(),
    getIt<SyncSpaceMigration>(),
  );

  for (final had in [true, false]) {
    test('the reference refused: no token, ${had ? 'the key of before' : 'no key'}, the removals still here', () async {
      final before = SyncKey.random();
      if (had) await keys.write(before);
      await db.postinoSettingsDao.write('accounts/a1', null, at: h.clock.now());
      final result = await activation(refusing: true).activate(_ada, _tokens, resume: (key: testSyncKey));
      expect(result, isA<Err<void>>());
      expect(h.keychain.values, isEmpty);
      expect((await keys.read())?.id, had ? before.id : null);
      expect(await db.postinoSettingsDao.watchDirty().first, 1);
    });
  }

  test('only a resume makes the removals give way: connecting from the Impostazioni uploads them (ADR 0016)', () async {
    await db.postinoSettingsDao.write('accounts/a1', null, at: h.clock.now());
    await activation().activate(_ada, _tokens);
    expect(await db.postinoSettingsDao.watchDirty().first, 1);
    await activation().activate(_ada, _tokens, resume: (key: null));
    expect(await db.postinoSettingsDao.watchDirty().first, 0);
  });
}
