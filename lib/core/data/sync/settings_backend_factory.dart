import 'package:get_it/get_it.dart';
import 'package:http/http.dart' as http;

import '../../domain/platform_services.dart';
import '../../domain/settings_backend.dart';
import '../../domain/sync_space.dart';
import '../dropbox/dropbox_http.dart';
import '../dropbox/dropbox_settings_backend.dart';
import '../gmail/drive_http.dart';
import '../gmail/drive_settings_backend.dart';
import '../s3/s3_credentials.dart';
import '../s3/s3_http.dart';
import '../s3/s3_settings_backend.dart';
import 'file_settings_backend.dart';

/// Where [space] keeps the Impostazioni di Postino, created on first use; tests register fakes by [SyncSpace.id]
/// beforehand. The one place that picks the concrete backend (ADR 0016, 0026).
SettingsBackend settingsBackendFor(SyncSpace space) {
  final g = GetIt.I;
  if (!g.isRegistered<SettingsBackend>(instanceName: space.id)) {
    g.registerLazySingleton<SettingsBackend>(() => newSettingsBackend(space, g(), g(), g()), instanceName: space.id);
  }
  return g<SettingsBackend>(instanceName: space.id);
}

/// A backend of [space] with its token, or its keys, in [tokens], registered nowhere: for a space not saved yet it goes with the
/// attempt.
SettingsBackend newSettingsBackend(SyncSpace space, SecureStore tokens, http.Client client, Clock clock) =>
    switch (space.service) {
      SyncService.drive => DriveSettingsBackend(DriveHttp(space.id, tokens, client, clock)),
      SyncService.dropbox => DropboxSettingsBackend(DropboxHttp(space.id, tokens, client, clock)),
      // Read at each call: connecting the space again changes its keys.
      SyncService.s3 => S3SettingsBackend(
        S3Http(() async => (await S3Credentials.read(tokens, space.id))?.access, client, clock),
      ),
    };

/// The file the user exports to and imports from (#143): in no space, asked for at each use.
SettingsBackend settingsFileBackend() => FileSettingsBackend(GetIt.I(), GetIt.I(), GetIt.I());
