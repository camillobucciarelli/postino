import 'package:flutter/widgets.dart';

import '../../../core/domain/result.dart';
import '../../../core/domain/sync_space.dart';
import '../../../core/presentation/sync_space_name.dart';
import '../../../design_system/design_system.dart';
import '../../../i18n/strings.g.dart';
import 'bucket_failure_text.dart';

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
  final name = syncServiceName(context, service);
  if (service == SyncService.s3) {
    if (bucketFailureText(context, failure) case final text?) return text;
  }
  return switch (failure) {
    DriveScopeFailure() => t.syncDenied,
    // No network, or the service is down: they look the same from here.
    OfflineFailure() => t.syncNoAnswer(service: name),
    // Nothing tries a consent again by itself, unlike a cycle.
    RateLimitFailure() => t.syncBusyService(service: name),
    _ => t.syncFailed(service: name),
  };
}
