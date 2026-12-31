import 'package:flutter/widgets.dart';

import '../../../core/domain/result.dart';
import '../../../core/domain/sync_space.dart';
import '../../../core/presentation/sync_space_name.dart';
import '../../../design_system/design_system.dart';
import '../../../i18n/strings.g.dart';
import 'sync_space_failure.dart';

/// Asks whether this device moves from the space [from] to [to], another cloud account (ADR 0026).
Future<bool> confirmSpaceChange(BuildContext context, SyncSpace from, SyncSpace to) {
  final t = context.t.impostazioni;
  return showPostinoConfirmDialog(
    context,
    title: t.syncChangeTitle,
    message: t.syncChangeMessage(from: syncSpaceName(context, from), to: syncSpaceName(context, to)),
    note: t.syncChangeNote,
    confirmLabel: t.syncChangeConfirm,
    cancelLabel: t.syncCancel,
  );
}

/// What to tell the user when connecting a space on [service] fails.
String spaceConnectError(BuildContext context, Failure failure, SyncService service) {
  final t = context.t.impostazioni;
  return switch (failure) {
    DriveScopeFailure() => t.syncDenied,
    OfflineFailure() => t.syncOffline,
    _ => syncSpaceFailureText(context, failure, service) ?? t.syncFailed(service: syncServiceName(context, service)),
  };
}
