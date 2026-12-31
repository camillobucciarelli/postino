import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:get_it/get_it.dart';
import 'package:intl/intl.dart';

import '../../../core/domain/platform_services.dart';
import '../../../core/domain/result.dart';
import '../../../core/domain/settings_sync_control.dart';
import '../../../core/domain/sync_space.dart';
import '../../../core/domain/sync_status.dart';
import '../../../core/presentation/sync_space_name.dart';
import '../../../design_system/design_system.dart';
import '../../../i18n/strings.g.dart';
import 'bucket_failure_text.dart';
import 'pairing_entry_dialog.dart';
import 'sync_space_failure.dart';

/// Whether the last cycle says this device must be paired, with a key it never had or with another one (ADR 0019).
bool needsPairing(SyncStatus? status) =>
    status?.failure is SyncNotPairedFailure || status?.failure is SyncKeyInvalidFailure;

/// How the last cycle with the active space went (#317): when it went through, or a banner with what to do. Its gap is
/// above it, inside the opening (#283); nothing before the first outcome.
class const SyncSpaceOutcome({
  super.key,
  required final SyncSpace space,
  required final SyncStatus? status,
  required final VoidCallback onReconnect,
}) extends StatelessWidget {
  /// When the last cycle went through: the time today, the date before.
  static String _synced(BuildContext context, DateTime at) {
    final t = context.t.impostazioni;
    final locale = Localizations.localeOf(context).languageCode;
    final d = at.toLocal();
    final n = GetIt.I<Clock>().now().toLocal();
    return d.year == n.year && d.month == n.month && d.day == n.day
        ? t.syncDoneAt(time: DateFormat.Hm(locale).format(d))
        : t.syncDoneOn(date: DateFormat.MMMd(locale).format(d));
  }

  /// Of a bucket the reason is known, and says what to put right in the form.
  String? _refusal(BuildContext context) => switch (status?.failure) {
    final f? when space.service == SyncService.s3 => bucketFailureText(context, f),
    _ => null,
  };

  @override
  Widget build(BuildContext context) {
    final t = context.t.impostazioni;
    final Widget? shown = switch (status) {
      // Not a failure to retry: this device must be paired (ADR 0019).
      SyncStatus(:final failure) when needsPairing(status) => PostinoBanner(
        key: const ValueKey('settings-sync-pair'),
        tone: PostinoBannerTone.warning,
        title: failure is SyncNotPairedFailure ? t.syncPairNeededTitle : t.syncKeyInvalidTitle,
        message: failure is SyncNotPairedFailure ? t.syncPairNeededBody : t.syncKeyInvalidBody,
        actionLabel: t.syncPairEnter,
        onAction: () => unawaited(showPairingEntry(context)),
      ),
      // Riprova would fail the same way: only a new consent gives the space a token that works (ADR 0026).
      // A bucket gone, or closed to these keys, asks for the same form; a wrong clock does not.
      SyncStatus(failure: AuthFailure() || DriveScopeFailure() || BucketFailure(problem: != BucketProblem.clock)) =>
        PostinoBanner(
          key: const ValueKey('settings-sync-reconnect'),
          tone: PostinoBannerTone.warning,
          title: t.syncReconnectTitle,
          message: _refusal(context) ?? t.syncReconnectBody(service: syncServiceName(context, space.service)),
          actionLabel: t.syncReconnect,
          onAction: onReconnect,
        ),
      // A live region: the screen reader says it as it comes.
      SyncStatus(failure: final f?) && final s when s.failed => PostinoBanner(
        key: const ValueKey('settings-sync-error'),
        tone: PostinoBannerTone.danger,
        title: t.syncCycleFailed,
        message: syncSpaceFailureText(context, f, space.service) ?? t.syncCycleReason(reason: '$f'),
        actionLabel: context.t.syncStatus.retry,
        onAction: () => unawaited(GetIt.I<SettingsSyncControl>().syncNow()),
      ),
      SyncStatus(syncedAt: final at?) => PostinoSyncStatus(
        key: const ValueKey('settings-sync-done'),
        state: PostinoSyncState.ok,
        label: _synced(context, at),
      ),
      _ => null,
    };
    return PostinoReveal(
      contentKey: shown?.key,
      child: shown == null
          ? null
          : Padding(
              padding: const EdgeInsets.only(top: PostinoSpacing.s2),
              child: shown,
            ),
    );
  }
}
