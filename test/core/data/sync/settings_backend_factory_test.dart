// The one place that picks where a space keeps the Impostazioni di Postino (#124, ADR 0016, 0026).
import 'package:flutter_test/flutter_test.dart';
import 'package:get_it/get_it.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:postino/core/data/gmail/drive_settings_backend.dart';
import 'package:postino/core/data/sync/settings_backend_factory.dart';
import 'package:postino/core/domain/platform_services.dart';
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

  test('a backend registered beforehand for the space is the one used', () {
    final fake = FakeSettingsBackend();
    g.registerSingleton<SettingsBackend>(fake, instanceName: a1.id);
    expect(settingsBackendFor(a1), same(fake));
  });
}
