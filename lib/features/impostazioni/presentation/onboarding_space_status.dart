import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:get_it/get_it.dart';
import 'package:signals_flutter/signals_flutter.dart';

import '../../../core/domain/result.dart';
import '../../../core/domain/settings_sync_control.dart';
import '../../../core/domain/sync_space.dart';
import '../../../core/domain/sync_space_repository.dart';
import '../../../core/presentation/sync_space_name.dart';
import '../../../design_system/design_system.dart';
import '../../../i18n/strings.g.dart';
import 'bucket_form.dart';
import 'onboarding_step.dart';
import 'sync_space_connect.dart';
import 'sync_space_outcome.dart';
import 'sync_space_progress.dart';

/// The active [space] on a device without Accounts: how its last cycle went and «Scollega», which goes back to the
/// welcome. The focus starts on «Indietro», the answer that changes nothing.
class const OnboardingSpaceStatus({super.key, required final SyncSpace space, required final VoidCallback onBack})
    extends StatefulWidget {
  @override
  State<OnboardingSpaceStatus> createState() => _OnboardingSpaceStatusState();
}

class _OnboardingSpaceStatusState() extends State<OnboardingSpaceStatus> {
  late final _outcome = streamSignal(() => GetIt.I<SettingsSyncControl>().watchStatus());
  var _busy = false;
  var _connecting = false;
  String? _error;

  /// The last consent gave another account: the next one must let the user pick, or the browser gives it again.
  var _wrongAccount = false;

  @override
  void dispose() {
    _outcome.dispose();
    super.dispose();
  }

  /// The same account only: another one is another space, and this way in would create its file and save it before the
  /// Abbinamento. It takes «Scollega», then «Uso già Postino».
  Future<void> _reconnect() async {
    if (_busy) return;
    if (widget.space.service == SyncService.s3) return _reconnectBucket();
    setState(() {
      _busy = _connecting = true;
      _error = null;
    });
    var other = false;
    final result = await GetIt.I<SyncSpaceRepository>().connect(
      widget.space.service,
      anotherAccount: _wrongAccount,
      confirmChange: (_, _) async {
        other = true;
        return false;
      },
    );
    _wrongAccount = other;
    if (result is Ok) unawaited(GetIt.I<SettingsSyncControl>().syncNow());
    if (!mounted) return;
    setState(() {
      _busy = _connecting = false;
      _error = switch (result) {
        _ when other => context.t.onboarding.spaceOtherAccount(address: widget.space.address),
        Ok() || Err(failure: CancelledFailure()) => null,
        Err(:final failure) => spaceConnectError(context, failure, widget.space.service),
      };
    });
  }

  /// Other keys for the same bucket, which the form does not let change.
  Future<void> _reconnectBucket() async {
    // Nothing to show: the form does it all. But the keychain may take its time to open it, and one is enough.
    _busy = true;
    final spaces = GetIt.I<SyncSpaceRepository>();
    final bucket = await spaces.bucket();
    if (!mounted) return;
    final space = await showBucketForm<SyncSpace>(
      context,
      bucket: bucket,
      locked: bucket != null,
      explain: (failure) => spaceConnectError(context, failure, SyncService.s3),
      connect: (access, cancel) =>
          spaces.connectBucket(access, cancel: cancel, confirmChange: (_, _) => Future.value(false)),
    );
    _busy = false;
    if (space != null) unawaited(GetIt.I<SettingsSyncControl>().syncNow());
  }

  Future<void> _disconnect() async {
    if (_busy) return;
    setState(() => _busy = true);
    final result = await GetIt.I<SyncSpaceRepository>().disconnect();
    if (!mounted) return;
    if (result is Ok) return widget.onBack();
    setState(() {
      _busy = false;
      _error = context.t.impostazioni.syncDisconnectFailed;
    });
  }

  @override
  Widget build(BuildContext context) => SignalBuilder(
    builder: (context) => OnboardingStep(
      title: context.t.onboarding.spaceTitle,
      message: context.t.onboarding.spaceBody(space: syncSpaceName(context, widget.space)),
      banner: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SyncSpaceProgress(
            progress: _connecting
                ? context.t.impostazioni.syncBusy(service: syncServiceName(context, widget.space.service))
                : null,
            error: _error,
          ),
          SyncSpaceOutcome(
            space: widget.space,
            status: _outcome.value.value?[widget.space.id],
            onReconnect: () => unawaited(_reconnect()),
          ),
          const SizedBox(height: PostinoSpacing.s2),
        ],
      ),
      action: PostinoButton(
        key: const ValueKey('onboarding-disconnect'),
        label: context.t.onboarding.spaceDisconnect,
        variant: PostinoButtonVariant.secondary,
        size: PostinoButtonSize.lg,
        onPressed: _disconnect,
      ),
      focusBack: true,
      onBack: widget.onBack,
    ),
  );
}
