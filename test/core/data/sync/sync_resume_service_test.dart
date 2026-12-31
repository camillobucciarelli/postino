// «Uso già Postino» (#459, ADR 0026): what the space just connected holds, and what is saved when.
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:postino/core/data/account_settings_json.dart';
import 'package:postino/core/data/oauth/oauth_tokens.dart';
import 'package:postino/core/data/postino_database.dart';
import 'package:postino/core/data/s3/s3_probe.dart';
import 'package:postino/core/data/sync/sync_key.dart';
import 'package:postino/core/data/sync/sync_key_store.dart';
import 'package:postino/core/data/sync/sync_resume_service.dart';
import 'package:postino/core/data/sync/sync_space_activation.dart';
import 'package:postino/core/domain/account.dart';
import 'package:postino/core/domain/found_space.dart';
import 'package:postino/core/domain/platform_services.dart';
import 'package:postino/core/domain/result.dart';
import 'package:postino/core/domain/settings_repository.dart';
import 'package:postino/core/domain/space_consent.dart';
import 'package:postino/core/domain/sync_space.dart';
import 'package:postino/main.dart';

import '../../../support/fake_s3.dart';
import '../../../support/fake_settings_backend.dart';
import '../../../support/harness.dart';

const _ada = SyncSpace(SyncService.drive, 'ada@gmail.com');
const _doc = {'schemaVersion': 3, 'entries': <String, Object?>{}};

void main() {
  late Harness h;
  var space = _ada;
  late FakeSettingsBackend file;
  late SecureStore memory;
  late SyncResumeService service;
  setUp(() async {
    h = await Harness.create();
    file = FakeSettingsBackend();
    space = _ada;
    service = SyncResumeService(
      getIt<SpaceConsent>(),
      getIt<SyncKeyStore>(),
      getIt<SyncSpaceActivation>(),
      getIt<S3Probe>(),
      getIt<PostinoDatabase>(),
      getIt<http.Client>(),
      h.clock,
      backendFor: (connecting, tokens, _, _) {
        expect(connecting, space);
        memory = tokens;
        return file;
      },
    );
  });

  /// Neither token nor space nor key on the device, and the file as it was: every way out before the end.
  Future<void> nothingSaved() async {
    expect(await getIt<SettingsRepository>().syncSpace(), isNull);
    expect(h.keychain.values, isEmpty);
    expect(h.deviceKeychain.values, isEmpty);
    expect((file.writeAttempts, file.drops), (0, 0));
  }

  Future<T> connect<T extends FoundSpace>() async =>
      (await service.connect(space.service) as Ok<FoundSpace>).value as T;
  Future<Failure> refused() async => (await service.connect(space.service) as Err<FoundSpace>).failure;

  test('a consent left or refused says so, and the file is not even read', () async {
    for (final f in const [CancelledFailure(), DriveScopeFailure(), OfflineFailure()]) {
      h.consent.failure = f;
      expect(await refused(), f);
    }
    expect(file.reads, 0);
    await nothingSaved();
  });

  test('Dropbox: the same way in; a file in clear there is damaged, never an older Postino\'s', () async {
    space = const SyncSpace(SyncService.dropbox, 'ada@dropbox.example');
    expect((await connect<EmptySpace>()).space, space);
    file
      ..mayBePlain = false
      ..file = '{"schemaVersion":2,"entries":{}}';
    expect(await refused(), isA<IntegrityFailure>());
    await nothingSaved();
    // With a key here too.
    await getIt<SyncKeyStore>().write(testSyncKey);
    expect(await refused(), isA<IntegrityFailure>());
  });

  test('no file: an empty space, and none is created', () async {
    expect((await connect<EmptySpace>()).space, _ada);
    await nothingSaved();
  });

  for (final (name, text, Matcher failure) in [
    ('in clear', '{"schemaVersion":2,"entries":{}}', isA<PlainSettingsFailure>()),
    ('from a newer Postino', '{"postinoEncrypted":99}', isA<NewerSettingsFailure>()),
    ('damaged', 'not a file', isA<IntegrityFailure>()),
  ]) {
    test('a file $name is refused, and never written', () async {
      file.file = text;
      expect(await refused(), failure);
      expect(file.file, text);
      await nothingSaved();
    });
  }

  test('offline at the read, or an error of the read: nothing is saved', () async {
    file.readFailure = const OfflineFailure();
    expect(await refused(), isA<OfflineFailure>());
    file
      ..readFailure = null
      ..readThrows = StateError('ada@gmail.com');
    final failure = await refused();
    expect(failure, isA<UnexpectedFailure>());
    expect('$failure', isNot(contains('ada')));
    await nothingSaved();
  });

  test('a sealed file: a wrong code opens nothing, the right one saves only at resume', () async {
    file.file = sealedWith(_doc);
    final locked = await connect<LockedSpace>();
    for (final code in ['P1 nonsense', SyncKey.random().code]) {
      expect((await locked.open(code) as Err).failure, isA<PairingCodeFailure>());
    }
    final open = (await locked.open(testSyncKey.code) as Ok<OpenSpace>).value;
    await nothingSaved();

    expect(await open.resume(), isA<Ok<void>>());
    expect(await getIt<SettingsRepository>().syncSpace(), _ada);
    expect(h.keychain.values.keys, ['oauth:drive:ada@gmail.com']);
    expect((await getIt<SyncKeyStore>().read())?.id, testSyncKey.id);
    expect(file.writeAttempts, 0);
  });

  test('a token refreshed while the user looked for the code is the one saved', () async {
    file.file = sealedWith(_doc);
    final locked = await connect<LockedSpace>();
    await OAuthTokens(access: 'fresh', refresh: 'rotated', expiresAt: DateTime.utc(2031)).write(memory, _ada.id);
    await (await locked.open(testSyncKey.code) as Ok<OpenSpace>).value.resume();
    expect((await OAuthTokens.read(h.keychain, _ada.id))?.refresh, 'rotated');
  });

  test('a device whose key opens the file already needs no code, and saves only at resume', () async {
    file.file = sealedWith(_doc);
    await getIt<SyncKeyStore>().write(testSyncKey);
    final open = await connect<OpenSpace>();
    expect(await getIt<SettingsRepository>().syncSpace(), isNull);
    expect(h.keychain.values, isEmpty);
    expect(await open.resume(), isA<Ok<void>>());
    expect(await getIt<SettingsRepository>().syncSpace(), _ada);
  });

  test('a keychain that refuses the key leaves no token and no space', () async {
    file.file = sealedWith(_doc);
    final open = (await (await connect<LockedSpace>()).open(testSyncKey.code) as Ok<OpenSpace>).value;
    h.deviceKeychain.failingWrites.add(SyncKeyStore.name);
    expect(await open.resume(), isA<Err<void>>());
    await nothingSaved();
  });

  test('a key regenerated here whose upload got no answer opens the file without a code', () async {
    file.file = sealedWith(_doc);
    await getIt<SyncKeyStore>().write(SyncKey.random());
    await getIt<SyncKeyStore>().writePending(testSyncKey);
    await (await connect<OpenSpace>()).resume();
    expect((await getIt<SyncKeyStore>().read())?.id, testSyncKey.id);
    expect(await getIt<SettingsRepository>().syncSpace(), _ada);
  });

  test('the voci name an Account only while one is live and this Postino knows its Provider', () async {
    final voci = getIt<PostinoDatabase>().postinoSettingsDao;
    expect(await service.hasSyncedAccounts(), isFalse);
    await voci.write(accountSettingsKey('jmap:a@b.com'), '{"address":"a@b.com","provider":"jmap"}', at: h.clock.now());
    expect(await service.hasSyncedAccounts(), isFalse);
    const ada = Account(
      id: 'gmail:ada@gmail.com',
      address: 'ada@gmail.com',
      provider: ProviderKind.gmail,
      color: 0,
      position: 0,
    );
    await voci.write(accountSettingsKey(ada.id), encodeAccountSettings(ada), at: h.clock.now());
    expect(await service.hasSyncedAccounts(), isTrue);
    await voci.write(accountSettingsKey(ada.id), null, at: h.clock.now().add(const Duration(seconds: 1)));
    expect(await service.hasSyncedAccounts(), isFalse);
  });

  group('from a bucket', () {
    late FakeS3 s3;
    setUp(() {
      space = s3Access.bucket.space;
      s3 = FakeS3();
      h.answer = s3.handle;
    });

    test('opened with the key here: its keys are saved only by the resume', () async {
      file.file = sealedWith({'schemaVersion': 3, 'entries': <String, Object?>{}});
      final found = (await service.connectBucket(s3Access) as Ok<FoundSpace>).value as LockedSpace;
      await nothingSaved();
      final open = (await found.open(testSyncKey.code) as Ok<OpenSpace>).value;
      await nothingSaved();
      expect(await open.resume(), isA<Ok<void>>());
      expect(await getIt<SettingsRepository>().syncSpace(), space);
      expect(h.keychain.values.keys, ['bucket:${space.id}']);
    });

    test('without the file, one that fails, or the form closed meanwhile: nothing saved', () async {
      expect((await service.connectBucket(s3Access) as Ok<FoundSpace>).value, isA<EmptySpace>());
      expect((await service.connectBucket(s3Access, cancel: Future.value()) as Err).failure, isA<CancelledFailure>());
      s3.conditional = false;
      expect((await service.connectBucket(s3Access) as Err).failure, isA<BucketFailure>());
      await nothingSaved();
    });
  });
}
