import 'package:flutter/widgets.dart';

import '../../../core/domain/sync_space.dart';
import '../../../core/presentation/sync_space_name.dart';
import '../../../design_system/design_system.dart';
import '../../../i18n/strings.g.dart';

/// The row of [service] in a PostinoSyncSpacePicker: where it keeps the file, or its account when it is the [active]
/// space, or that the browser is waiting while it is [busy]. In a choice (`exclusive`) it says whether it is the
/// current one.
PostinoServiceRow syncServiceRow(
  BuildContext context,
  SyncService service, {
  required VoidCallback? onTap,
  SyncSpace? active,
  bool exclusive = false,
  bool busy = false,
  FocusNode? focusNode,
  bool autofocus = false,
}) {
  final t = context.t.impostazioni;
  final name = syncServiceName(context, service);
  final current = active != null && active.service == service ? active : null;
  return PostinoServiceRow(
    key: ValueKey('sync-${service.name}'),
    name: name,
    initial: name.characters.first,
    details: switch (current) {
      _ when busy => [t.syncRowBusy],
      final space? => [space.address, t.syncRowReconnect],
      null => [
        switch (service) {
          SyncService.drive => t.syncDriveWhere,
          SyncService.dropbox => t.syncDropboxWhere,
        },
      ],
    },
    opensHint: t.syncRowOpens,
    selected: exclusive ? current != null : null,
    busy: busy,
    focusNode: focusNode,
    autofocus: autofocus,
    onTap: onTap,
  );
}
