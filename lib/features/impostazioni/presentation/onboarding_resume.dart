import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:get_it/get_it.dart';

import '../../../core/domain/found_space.dart';
import '../../../core/domain/result.dart';
import '../../../core/domain/settings_sync_control.dart';
import '../../../core/domain/sync_resume_repository.dart';
import '../../../core/domain/sync_space.dart';
import '../../../core/domain/sync_space_repository.dart';
import '../../../core/presentation/sync_space_name.dart';
import '../../../design_system/design_system.dart';
import '../../../i18n/strings.g.dart';
import 'bucket_form.dart';
import 'onboarding_step.dart';
import 'pairing_entry_dialog.dart';
import 'sync_service_row.dart';
import 'sync_space_connect.dart';
import 'sync_space_progress.dart';

/// «Uso già Postino» (ADR 0026): pick the service of the other device's space and connect it, pair, then the Accounts
/// of its file open the Posta. A space without a file says so and offers another account, or another space: here the
/// file is never created. Nothing is saved before the Abbinamento, so leaving at any point leaves nothing. With no
/// Account in the file, [onBack] once it is connected.
class const OnboardingResume({super.key, required final VoidCallback onBack}) extends StatefulWidget {
  @override
  State<OnboardingResume> createState() => _OnboardingResumeState();
}

/// What is in progress, and the step waits for.
enum _Busy() {
  consent,
  accounts,
}

class _OnboardingResumeState() extends State<OnboardingResume> {
  _Busy? _busy;
  String? _error;

  /// The service being connected, or the last one tried.
  SyncService? _service;

  /// The space without a file: the step that says so is on screen.
  SyncSpace? _empty;

  /// Counts the ways out of a consent in progress: an answer that comes after one is dropped.
  var _attempt = 0;

  late final _services = GetIt.I<SyncSpaceRepository>().services;

  Future<void> _connect(SyncService service, {bool anotherAccount = false}) async {
    if (_busy != null) return;
    if (service == SyncService.s3) return _connectBucket();
    final attempt = ++_attempt;
    setState(() {
      _busy = _Busy.consent;
      _service = service;
      _error = null;
    });
    final result = await GetIt.I<SyncResumeRepository>().connect(service, anotherAccount: anotherAccount);
    if (!mounted || attempt != _attempt) return;
    setState(() {
      _busy = null;
      _empty = switch (result) {
        Ok(value: EmptySpace(:final space)) => space,
        // Backing out of the service's page stays where it was.
        Err(failure: CancelledFailure()) => _empty,
        _ => null,
      };
      _error = switch (result) {
        Ok() || Err(failure: CancelledFailure()) => null,
        Err(:final failure) => _why(failure, service),
      };
    });
    if (result case Ok(:final value)) await _take(value, service);
  }

  /// The form says its own errors, those of the file too, and stays open; left, everything is as it was.
  Future<void> _connectBucket() async {
    setState(() {
      _service = SyncService.s3;
      _error = null;
    });
    final found = await showBucketForm<FoundSpace>(
      context,
      explain: (failure) => _why(failure, SyncService.s3),
      connect: (access, cancel) => GetIt.I<SyncResumeRepository>().connectBucket(access, cancel: cancel),
    );
    if (found == null || !mounted) return;
    setState(() => _empty = found is EmptySpace ? found.space : null);
    await _take(found, SyncService.s3);
  }

  /// Opens what was [found]: with the code if it takes one, then the Accounts.
  Future<void> _take(FoundSpace found, SyncService service) async {
    switch (found) {
      case LockedSpace(:final open):
        OpenSpace? opened;
        final paired = await showPairingEntry(
          context,
          pair: (code) async {
            final result = await open(code);
            if (result case Ok(:final value)) opened = value;
            return result;
          },
        );
        // Only once the dialog says so: a code still being checked when the user leaves it saves nothing.
        if (opened case final space? when paired && mounted) await _resume(space, service);
      case OpenSpace():
        await _resume(found, service);
      case EmptySpace():
    }
  }

  /// Saves the space, then its first cycle: the Accounts take the place of the onboarding as they arrive.
  Future<void> _resume(OpenSpace space, SyncService service) async {
    setState(() => _busy = _Busy.accounts);
    if (await space.resume() case Err(:final failure)) {
      if (!mounted) return;
      return setState(() {
        _busy = null;
        _error = _why(failure, service);
      });
    }
    await GetIt.I<SettingsSyncControl>().syncNow();
    final coming = await GetIt.I<SyncResumeRepository>().hasSyncedAccounts();
    if (mounted && !coming) widget.onBack();
  }

  String _why(Failure failure, SyncService service) => switch (failure) {
    PlainSettingsFailure() => context.t.onboarding.resumePlain(service: syncServiceName(context, service)),
    NewerSettingsFailure() => context.t.onboarding.resumeNewer(service: syncServiceName(context, service)),
    IntegrityFailure() => context.t.onboarding.resumeDamaged(service: syncServiceName(context, service)),
    _ => spaceConnectError(context, failure, service),
  };

  void _back() {
    _attempt++;
    if (_empty == null) return widget.onBack();
    setState(() {
      _empty = null;
      _busy = null;
      _error = null;
    });
  }

  @override
  Widget build(BuildContext context) {
    final empty = _empty;
    return PostinoFadeThrough(
      transitionKey: empty == null,
      child: empty == null ? _choice(context) : _nothingIn(context, empty),
    );
  }

  /// The services: a row is the action, and says itself that the browser is waiting.
  Widget _choice(BuildContext context) {
    final t = context.t.onboarding;
    final connecting = _busy == _Busy.consent ? _service : null;
    return OnboardingStep(
      title: t.resumeTitle,
      message: t.resumeBody,
      banner: SyncSpaceProgress(progress: _busy == _Busy.accounts ? t.resumeAccounts : null, error: _error),
      action: PostinoSyncSpacePicker(
        services: [
          for (final (i, service) in _services.indexed)
            syncServiceRow(
              context,
              service,
              busy: service == connecting,
              // Back from the space of another service, or from a refusal, the focus is on the one tried.
              autofocus: _service == null ? i == 0 : service == _service,
              onTap: _busy == null ? () => unawaited(_connect(service)) : null,
            ),
        ],
      ),
      actionEdgeToEdge: true,
      onBack: _back,
    );
  }

  /// The space [empty] has no file: another account of the same service, or another service.
  Widget _nothingIn(BuildContext context, SyncSpace empty) {
    final t = context.t.onboarding;
    final service = syncServiceName(context, empty.service);
    final bucket = empty.service == SyncService.s3;
    return OnboardingStep(
      title: t.emptyTitle,
      message: bucket
          ? t.emptyBucketBody(address: empty.address)
          : t.emptyBody(service: service, address: empty.address),
      banner: SyncSpaceProgress(
        progress: switch (_busy) {
          _Busy.consent => context.t.impostazioni.syncBusy(service: service),
          _Busy.accounts => t.resumeAccounts,
          null => null,
        },
        error: _error,
      ),
      action: PostinoButton(
        key: const ValueKey('onboarding-another-account'),
        label: bucket ? t.emptyBucketRetry : t.emptyRetry,
        size: PostinoButtonSize.lg,
        autofocus: true,
        onPressed: () => _connect(empty.service, anotherAccount: true),
      ),
      backLabel: t.emptyOtherSpace,
      onBack: _back,
    );
  }
}
