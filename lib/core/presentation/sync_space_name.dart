import 'package:flutter/widgets.dart';

import '../../i18n/strings.g.dart';
import '../domain/sync_space.dart';

/// The name the user knows [service] by.
String syncServiceName(BuildContext context, SyncService service) => switch (service) {
  SyncService.drive => context.t.impostazioni.syncDrive,
  SyncService.dropbox => context.t.impostazioni.syncDropbox,
  SyncService.s3 => context.t.impostazioni.syncS3,
};

/// How [space] reads wherever it is named: «Google Drive · nome@example.com».
String syncSpaceName(BuildContext context, SyncSpace space) =>
    '${syncServiceName(context, space.service)} · ${space.address}';
