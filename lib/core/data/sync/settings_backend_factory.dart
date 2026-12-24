import 'package:get_it/get_it.dart';

import '../../domain/settings_backend.dart';
import '../gmail/drive_http.dart';
import '../gmail/drive_settings_backend.dart';
import 'file_settings_backend.dart';

/// Where the Account [accountId] keeps the Impostazioni di Postino, created on first use; tests register fakes
/// by Account id beforehand. The one place that picks the concrete backend (ADR 0016).
SettingsBackend settingsBackendFor(String accountId) {
  final g = GetIt.I;
  if (!g.isRegistered<SettingsBackend>(instanceName: accountId)) {
    // ponytail: Drive is the only backend of an Account; other Providers branch here.
    g.registerLazySingleton<SettingsBackend>(
      () => DriveSettingsBackend(DriveHttp(accountId, g(), g(), g())),
      instanceName: accountId,
    );
  }
  return g<SettingsBackend>(instanceName: accountId);
}

/// The file the user exports to and imports from (#143): on no Account, asked for at each use.
SettingsBackend settingsFileBackend() => FileSettingsBackend(GetIt.I(), GetIt.I(), GetIt.I());
