import 'package:flutter/widgets.dart';

import '../../../core/domain/result.dart';
import '../../../core/domain/sync_space.dart';
import '../../../core/presentation/sync_space_name.dart';
import '../../../i18n/strings.g.dart';
import 'bucket_failure_text.dart';

/// What a [failure] of the cycle with the space on [service] means for the user and what to do; null for one with no text of its own.
String? syncSpaceFailureText(BuildContext context, Failure failure, SyncService service) {
  final t = context.t.impostazioni;
  final name = syncServiceName(context, service);
  return switch (failure) {
    SpaceFullFailure() => t.syncFull(service: name),
    // The device is online: the service is what does not answer.
    OfflineFailure() => t.syncUnreachable(service: name),
    RateLimitFailure() => t.syncRateLimited(service: name),
    SettingsConflictFailure() => t.syncConflict,
    BucketFailure(:final problem) => bucketProblemText(context, problem),
    IntegrityFailure() => t.syncDamaged(service: name),
    _ => null,
  };
}
