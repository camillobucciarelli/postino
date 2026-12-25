// The sync of a Postino before ADR 0026, on a Gmail Account, becomes a Spazio di sincronizzazione (#459).
import 'dart:async';
import 'dart:convert';

import 'package:fake_async/fake_async.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:postino/core/data/accounts_lock.dart';
import 'package:postino/core/data/device_settings_store.dart';
import 'package:postino/core/data/gmail/google_client.dart';
import 'package:postino/core/data/oauth/oauth_tokens.dart';
import 'package:postino/core/data/postino_database.dart';
import 'package:postino/core/data/sync/sync_space_migration.dart';
import 'package:postino/core/domain/account.dart';
import 'package:postino/core/domain/sync_space.dart';

import '../../../support/fake_platform.dart';

const _account = 'gmail:ada@gmail.com';
const _space = SyncSpace(SyncService.drive, 'ada@gmail.com');
const _mail = 'https://mail.google.com/';
const _drive = 'https://www.googleapis.com/auth/drive.appdata';
final _now = DateTime.utc(2026, 12, 25);

void main() {
  late PostinoDatabase db;
  late DeviceSettingsStore settings;
  late FakeSecureStore keychain;
  late AccountsLock lock;
  late List<http.Request> requests;
  late Future<http.Response> Function() refresh;
  late SyncSpaceMigration migration;
  late FakeConnectivity network;

  setUp(() async {
    db = PostinoDatabase.inMemory();
    settings = DeviceSettingsStore(db);
    keychain = FakeSecureStore();
    lock = AccountsLock();
    requests = [];
    network = FakeConnectivity();
    refresh = () async => fail('no request expected');
    migration = SyncSpaceMigration(
      db,
      settings,
      keychain,
      lock,
      MockClient((r) {
        requests.add(r);
        return refresh();
      }),
      FakeClock(_now),
      network,
      client: const GoogleClient('test'),
      retryAfter: const Duration(milliseconds: 1),
    );
  });
  tearDown(() async {
    migration.stop();
    await db.close();
  });

  /// A device that synced on [_account], its tokens with [scopes]; none with [scopes] null.
  Future<void> synced({List<String>? scopes, AccountStatus status = AccountStatus.attivo}) async {
    await db.accountsDao.upsert(
      Account(
        id: _account,
        address: 'ada@gmail.com',
        provider: ProviderKind.gmail,
        color: 0,
        position: 0,
        status: status,
      ),
    );
    await db.deviceSettingsDao.write(legacySyncAccountKey, _account);
    if (scopes != null) {
      await OAuthTokens(access: 'a', refresh: 'r', expiresAt: _now, scopes: scopes).write(keychain, _account);
    }
  }

  Future<OAuthTokens?> spaceTokens() => OAuthTokens.read(keychain, _space.id);

  http.Response answer(Map<String, Object?> body, [int status = 200]) => http.Response(jsonEncode(body), status);

  test('the space takes a copy of the token, without a sign-in nor a request; the Account keeps its own', () async {
    await synced(scopes: [_mail, _drive]);
    expect(await migration.run(), isTrue);

    expect(await settings.syncSpace(), _space);
    expect(await settings.syncSpaceReached(), isFalse, reason: 'until its first cycle');
    expect(keychain.values['oauth:${_space.id}'], keychain.values['oauth:$_account']);
    expect(await db.deviceSettingsDao.read(legacySyncAccountKey), isNull);
    expect(requests, isEmpty);
  });

  test('with no sync before there is nothing to do; run again, it changes nothing', () async {
    expect(await migration.run(), isTrue);
    expect(await settings.syncSpace(), isNull);
    expect(keychain.reads, 0);

    await synced(scopes: [_mail, _drive]);
    await migration.run();
    await settings.setSyncSpace(null);
    await migration.run();
    expect(await settings.syncSpace(), isNull);
  });

  group('the space is born without a token, to connect again,', () {
    Future<void> toReconnect() async {
      expect(await migration.run(), isTrue);
      expect(await settings.syncSpace(), _space);
      expect(await spaceTokens(), isNull);
    }

    test('without tokens', () async {
      await synced();
      await toReconnect();
    });

    test('when they do not open Drive', () async {
      await synced(scopes: [_mail]);
      await toReconnect();
    });

    test('when the Account is da ricollegare', () async {
      await synced(scopes: [_mail, _drive], status: AccountStatus.daRicollegare);
      await toReconnect();
    });

    test('when the Account is no longer here', () async {
      await synced(scopes: [_mail, _drive]);
      await db.accountsDao.deleteByAccount(_account);
      await toReconnect();
    });

    test('when Google refuses to say the permissions of an old token', () async {
      await synced(scopes: []);
      refresh = () async => answer({'error': 'invalid_grant'}, 400);
      await toReconnect();
    });
  });

  test('an old token without its permissions learns them from a refresh', () async {
    await synced(scopes: []);
    refresh = () async => answer({'access_token': 'b', 'expires_in': 3600, 'scope': '$_mail $_drive'});
    await migration.run();
    final copied = (await spaceTokens())!;
    expect(copied.refresh, 'r');
    expect(copied.scopes, [_mail, _drive]);
  });

  test('without the network an old token waits, and is copied once it is back', () async {
    await synced(scopes: []);
    refresh = () async => requests.length < 3
        ? throw http.ClientException('offline')
        : answer({'access_token': 'b', 'expires_in': 3600, 'scope': _drive});
    expect(await migration.run(), isTrue);
    expect(requests, hasLength(3));
    expect((await spaceTokens())?.access, 'b');
  });

  test('a passing refusal of Google is not a refused token: tried again, no new sign-in', () async {
    await synced(scopes: []);
    refresh = () async => requests.length < 2
        ? answer({'error': 'rate_limit_exceeded'}, 429)
        : answer({'access_token': 'b', 'expires_in': 3600, 'scope': _drive});
    expect(await migration.run(), isTrue);
    expect((await spaceTokens())?.access, 'b');
  });

  test('a locked keychain is not a missing token: nothing is decided until it opens', () async {
    await synced(scopes: [_mail, _drive]);
    keychain.failure = Exception('locked');
    final run = migration.run();
    await Future<void>.delayed(const Duration(milliseconds: 20));
    expect(await settings.syncSpace(), isNull);
    expect(await db.deviceSettingsDao.read(legacySyncAccountKey), _account);

    keychain.failure = null;
    expect(await run, isTrue);
    expect(await settings.syncSpace(), _space);
    expect(await spaceTokens(), isNotNull);
  });

  test('cut short after the token, the next start ends it', () async {
    await synced(scopes: [_mail, _drive]);
    await OAuthTokens(access: 'half', refresh: 'r', expiresAt: _now).write(keychain, _space.id);
    await migration.run();
    expect((await spaceTokens())?.access, 'a');
    expect(await settings.syncSpace(), _space);
  });

  test('a token that cannot be written leaves the older sync as it was, to try again', () async {
    await synced(scopes: [_mail, _drive]);
    keychain.failingWrites.add('oauth:${_space.id}');
    final run = migration.run();
    await Future<void>.delayed(const Duration(milliseconds: 20));
    expect(await settings.syncSpace(), isNull);
    migration.stop();
    expect(await run, isFalse, reason: 'the sync must not start');
    expect(await db.deviceSettingsDao.read(legacySyncAccountKey), _account);
  });

  test('a choice made by the user meanwhile stands', () async {
    await synced(scopes: [_mail, _drive]);
    final busy = Completer<void>();
    final held = lock.run(() => busy.future);
    final run = migration.run();
    await pumpEventQueue();
    const chosen = SyncSpace(SyncService.drive, 'bob@gmail.com');
    await settings.setSyncSpace(chosen);
    busy.complete();
    await held;
    expect(await run, isTrue);
    expect(await settings.syncSpace(), chosen);
    expect(await spaceTokens(), isNull);
  });

  test('a background task tries once and leaves the rest to the app; the space to move is known meanwhile', () async {
    await synced(scopes: [_mail, _drive]);
    keychain.failure = Exception('locked');
    expect(await migration.attempt(), isFalse);
    expect(await migration.pending(), _space);
    keychain.failure = null;
    expect(await migration.attempt(), isTrue);
    expect(await migration.pending(), isNull);
    expect(await settings.syncSpace(), _space);
  });

  for (final (name, cause) in [
    ('the network back', () => network.online = true),
    ('the app back in foreground', () => migration.retry()),
  ]) {
    test('$name does not wait for the next retry', () async {
      migration = SyncSpaceMigration(
        db,
        settings,
        keychain,
        lock,
        MockClient((_) => fail('no request expected')),
        FakeClock(_now),
        network,
      );
      await synced(scopes: [_mail, _drive]);
      keychain.failure = Exception('locked');
      final run = migration.run();
      await pumpEventQueue();
      expect(await settings.syncSpace(), isNull);
      keychain.failure = null;
      cause();
      expect(await run.timeout(const Duration(seconds: 5)), isTrue);
      expect(await settings.syncSpace(), _space);
    });
  }

  test('a space chosen while a try is in flight, which then fails, does not wait for the next retry', () async {
    migration = SyncSpaceMigration(
      db,
      settings,
      keychain,
      lock,
      MockClient((r) {
        requests.add(r);
        return refresh();
      }),
      FakeClock(_now),
      network,
      client: const GoogleClient('test'),
    );
    await synced(scopes: []);
    final google = Completer<http.Response>();
    refresh = () => google.future;
    final run = migration.run();
    while (requests.isEmpty) {
      await pumpEventQueue();
    }
    await settings.setSyncSpace(_space);
    migration.retry();
    google.complete(answer({}, 503));
    expect(await run.timeout(const Duration(seconds: 5)), isTrue);
    expect(requests, hasLength(1));
  });

  test('stopped while it waits, the retry does not fire', () {
    fakeAsync((time) {
      final db = PostinoDatabase.inMemory();
      final m = SyncSpaceMigration(
        db,
        DeviceSettingsStore(db),
        keychain,
        lock,
        MockClient((_) => fail('')),
        FakeClock(_now),
        network,
      );
      keychain.failure = Exception('locked');
      unawaited(
        db.accountsDao.upsert(
          const Account(id: _account, address: 'ada@gmail.com', provider: ProviderKind.gmail, color: 0, position: 0),
        ),
      );
      unawaited(db.deviceSettingsDao.write(legacySyncAccountKey, _account));
      time.flushMicrotasks();
      bool? done;
      unawaited(m.run().then((d) => done = d));
      time.elapse(const Duration(seconds: 31));
      expect(keychain.reads, 2);
      m.stop();
      time.elapse(const Duration(hours: 1));
      expect((keychain.reads, done), (2, false));
      unawaited(db.close());
      time.flushMicrotasks();
    });
  });
}
