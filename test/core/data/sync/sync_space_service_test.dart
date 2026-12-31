// Connecting, changing and disconnecting the Spazio di sincronizzazione (#459, ADR 0026).
import 'dart:async';

import 'package:fake_async/fake_async.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:postino/core/data/device_settings_store.dart';
import 'package:postino/core/data/mail_store.dart';
import 'package:postino/core/data/postino_database.dart';
import 'package:postino/core/domain/account.dart';
import 'package:postino/core/domain/accounts_repository.dart';
import 'package:postino/core/domain/result.dart';
import 'package:postino/core/domain/settings_repository.dart';
import 'package:postino/core/domain/sync_space.dart';
import 'package:postino/core/domain/sync_space_repository.dart';
import 'package:postino/main.dart';

import '../../../support/harness.dart';

const _ada = SyncSpace(SyncService.drive, 'ada@gmail.com');
const _bob = SyncSpace(SyncService.drive, 'bob@gmail.com');

void main() {
  late Harness h;
  late SyncSpaceRepository spaces;
  late SettingsRepository settings;
  final asked = <(SyncSpace, SyncSpace)>[];
  var answer = true;
  setUp(() async {
    h = await Harness.create();
    spaces = getIt<SyncSpaceRepository>();
    settings = getIt<SettingsRepository>();
    asked.clear();
    answer = true;
  });

  Future<Result<SyncSpace>> connect([SyncService service = SyncService.drive]) => spaces.connect(
    service,
    confirmChange: (from, to) async {
      asked.add((from, to));
      return answer;
    },
  );

  test('without any Account: the token goes to the keychain, the space is active, no Account appears', () async {
    h.consent.address = 'Ada@Gmail.com';
    expect(await connect(), isA<Ok<SyncSpace>>().having((r) => r.value, 'space', _ada));

    expect(await settings.syncSpace(), _ada);
    expect(h.keychain.values.keys, ['oauth:drive:ada@gmail.com']);
    expect(await getIt<MailStore>().accounts(), isEmpty);
    expect(asked, isEmpty);
    expect(h.consent.drives, 1);
  });

  test('a consent refused, or left, changes nothing', () async {
    await connect();
    final before = Map.of(h.keychain.values);
    h.consent.address = 'bob@gmail.com';
    for (final failure in const [DriveScopeFailure(), CancelledFailure()]) {
      h.consent.failure = failure;
      expect((await connect() as Err).failure, failure);
    }
    expect(await settings.syncSpace(), _ada);
    expect(h.keychain.values, before);
  });

  test('the same cloud account connects the space again, with the new token, without asking', () async {
    await connect();
    await connect();
    expect(asked, isEmpty);
    expect(h.keychain.values['oauth:${_ada.id}'], contains('refresh-token-2'));
  });

  test('another cloud account is a change: refused keeps the old space, accepted leaves no token of it', () async {
    await connect();
    h.consent.address = 'bob@gmail.com';
    answer = false;
    expect((await connect() as Err).failure, isA<CancelledFailure>());
    expect(asked, [(_ada, _bob)]);
    expect(await settings.syncSpace(), _ada);
    expect(h.keychain.values.keys, ['oauth:${_ada.id}']);

    answer = true;
    await connect();
    expect(await settings.syncSpace(), _bob);
    expect(h.keychain.values.keys, ['oauth:${_bob.id}']);
  });

  test('from Drive to Dropbox and back: a change like any other, one token at a time', () async {
    const dropbox = SyncSpace(SyncService.dropbox, 'ada@dropbox.example');
    expect(spaces.services, SyncService.values);
    await connect();
    await connect(SyncService.dropbox);
    expect(await settings.syncSpace(), dropbox);
    expect(h.keychain.values.keys, ['oauth:${dropbox.id}']);
    await connect();
    expect(asked, [(_ada, dropbox), (dropbox, _ada)]);
    expect(h.keychain.values.keys, ['oauth:${_ada.id}']);
  });

  test('the same address on the two services is two spaces', () async {
    h.dropbox.address = 'ada@gmail.com';
    await connect();
    await connect(SyncService.dropbox);
    expect(asked, hasLength(1));
    expect(await settings.syncSpace(), const SyncSpace(SyncService.dropbox, 'ada@gmail.com'));
  });

  test('without a Dropbox App key only Google Drive is offered', () {
    h.dropbox.available = false;
    expect(spaces.services, [SyncService.drive]);
  });

  test('the change stands even if the keychain keeps the token of the space left', () async {
    await connect();
    h
      ..consent.address = 'bob@gmail.com'
      ..keychain.deleteFailure = Exception('locked');
    expect(await connect(), isA<Ok<SyncSpace>>());
    expect(await settings.syncSpace(), _bob);
  });

  test('the space of an older Postino still to move is left only after asking; then nothing is left to move', () async {
    final device = getIt<PostinoDatabase>().deviceSettingsDao;
    await device.write(legacySyncAccountKey, 'gmail:ada@gmail.com');
    h.consent.address = 'bob@gmail.com';
    answer = false;
    await connect();
    expect(asked, [(_ada, _bob)]);
    expect(await device.read(legacySyncAccountKey), isNotNull);

    answer = true;
    await connect();
    expect(await settings.syncSpace(), _bob);
    expect(await device.read(legacySyncAccountKey), isNull);
  });

  test('a keychain that refuses the new token keeps the old space', () async {
    await connect();
    h.consent.address = 'bob@gmail.com';
    h.keychain.failingWrites.add('oauth:${_bob.id}');
    expect(await connect(), isA<Err<SyncSpace>>());
    expect(await settings.syncSpace(), _ada);
    expect(h.keychain.values['oauth:${_ada.id}'], contains('refresh-token-1'));
  });

  test('disconnecting deletes the token, tells Google nothing and leaves the Account on the same address', () async {
    h.providerFor('gmail:ada@gmail.com');
    await getIt<AccountsRepository>().connectGmail();
    await connect();

    expect(await spaces.disconnect(), isA<Ok<void>>());
    expect(await settings.syncSpace(), isNull);
    expect(h.keychain.values.keys, ['oauth:gmail:ada@gmail.com']);
    expect(h.httpRequests, isEmpty);
  });

  test('a token that cannot be deleted keeps the space, to try again', () async {
    await connect();
    h.keychain.deleteFailure = Exception('locked');
    expect(await spaces.disconnect(), isA<Err<void>>());
    expect(await settings.syncSpace(), _ada);
  });

  group('the mail permission left in the space', () {
    const account = Account(
      id: 'gmail:ada@gmail.com',
      address: 'ada@gmail.com',
      provider: ProviderKind.gmail,
      color: 0,
      position: 0,
    );
    const imap = Account(
      id: 'imap:ada@gmail.com',
      address: 'ada@gmail.com',
      provider: ProviderKind.imap,
      color: 0,
      position: 1,
    );
    const other = Account(
      id: 'gmail:bob@gmail.com',
      address: 'bob@gmail.com',
      provider: ProviderKind.gmail,
      color: 0,
      position: 2,
    );

    test('is there for a token copied from the Account, of that Account only, until it is connected again', () async {
      expect(await spaces.keepsMailPermissionOf(account), isFalse, reason: 'no space');
      // As the migration leaves it: the token of the Account.
      h.providerFor(account.id);
      await getIt<AccountsRepository>().connectGmail();
      await h.keychain.write('oauth:${_ada.id}', h.keychain.values['oauth:${account.id}']!);
      await settings.setSyncSpace(_ada);

      expect(await spaces.keepsMailPermissionOf(account), isTrue);
      expect(await spaces.keepsMailPermissionOf(imap), isFalse);
      expect(await spaces.keepsMailPermissionOf(other), isFalse);

      await connect();
      expect(await spaces.keepsMailPermissionOf(account), isFalse);
    });

    test('a keychain that never answers does not hold the question', () {
      fakeAsync((time) {
        bool? keeps;
        unawaited(settings.setSyncSpace(_ada));
        time.flushMicrotasks();
        h.keychain.readGate = Completer<void>().future;
        unawaited(spaces.keepsMailPermissionOf(account).then((k) => keeps = k));
        time.elapse(const Duration(seconds: 4));
        expect(keeps, isFalse);
      });
    });

    test('a keychain that cannot be read never stops the question', () async {
      await settings.setSyncSpace(_ada);
      h.keychain.failure = Exception('locked');
      expect(await spaces.keepsMailPermissionOf(account), isFalse);
    });
  });
}
