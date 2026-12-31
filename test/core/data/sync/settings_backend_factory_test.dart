// The one place that picks where a space keeps the Impostazioni di Postino (#124, ADR 0016, 0026).
import 'package:flutter_test/flutter_test.dart';
import 'package:get_it/get_it.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:postino/core/data/dropbox/dropbox_settings_backend.dart';
import 'package:postino/core/data/gmail/drive_settings_backend.dart';
import 'package:postino/core/data/oauth/oauth_tokens.dart';
import 'package:postino/core/data/sync/settings_backend_factory.dart';
import 'package:postino/core/domain/platform_services.dart';
import 'package:postino/core/domain/result.dart';
import 'package:postino/core/domain/settings_backend.dart';
import 'package:postino/core/domain/sync_space.dart';

import '../../../support/fake_platform.dart';
import '../../../support/fake_settings_backend.dart';

void main() {
  final g = GetIt.I;
  const a1 = SyncSpace(SyncService.drive, 'a1');
  setUp(() {
    g
      ..registerSingleton<SecureStore>(FakeSecureStore())
      ..registerSingleton<http.Client>(MockClient((_) async => http.Response('', 500)))
      ..registerSingleton<Clock>(FakeClock(DateTime.utc(2026, 11, 5)));
  });
  tearDown(g.reset);

  test('a space gets its Drive file, one backend per cloud account', () {
    final backend = settingsBackendFor(a1);
    expect(backend, isA<DriveSettingsBackend>());
    expect(settingsBackendFor(a1), same(backend));
    expect(settingsBackendFor(const SyncSpace(SyncService.drive, 'a2')), isNot(same(backend)));
  });

  test('a space on Dropbox gets its Dropbox file, apart from the Drive of the same address', () {
    const dropbox = SyncSpace(SyncService.dropbox, 'a1');
    expect(settingsBackendFor(dropbox), isA<DropboxSettingsBackend>());
    expect(settingsBackendFor(a1), isA<DriveSettingsBackend>());
  });

  test('a backend for a space not saved yet uses the token it is given, and is registered nowhere', () async {
    final tokens = FakeSecureStore();
    await OAuthTokens(access: 'mine', refresh: 'r', expiresAt: DateTime.utc(2030)).write(tokens, a1.id);
    final sent = <String?>[];
    final client = MockClient((r) async {
      sent.add(r.headers['authorization']);
      return http.Response('{"files":[]}', 200);
    });
    expect(await newSettingsBackend(a1, tokens, client, g()).read(), isA<Ok<List<String>>>());
    expect(sent, ['Bearer mine']);
    expect(g.isRegistered<SettingsBackend>(instanceName: a1.id), isFalse);
  });

  test('a backend registered beforehand for the space is the one used', () {
    final fake = FakeSettingsBackend();
    g.registerSingleton<SettingsBackend>(fake, instanceName: a1.id);
    expect(settingsBackendFor(a1), same(fake));
  });
}
