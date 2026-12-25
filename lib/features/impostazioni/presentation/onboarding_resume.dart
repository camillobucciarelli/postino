import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:get_it/get_it.dart';

import '../../../core/domain/found_space.dart';
import '../../../core/domain/result.dart';
import '../../../core/domain/settings_sync_control.dart';
import '../../../core/domain/sync_resume_repository.dart';
import '../../../core/domain/sync_space.dart';
import '../../../design_system/design_system.dart';
import '../../../i18n/strings.g.dart';
import 'onboarding_step.dart';
import 'pairing_entry_dialog.dart';
import 'sync_space_connect.dart';
import 'sync_space_progress.dart';

/// «Uso già Postino» (ADR 0026): connect the space of the other device, pair, then the Accounts of its file open the
/// Posta. A space without a file says so and offers another account: here the file is never created. Nothing is saved
/// before the Abbinamento, so leaving at any point leaves nothing. With no Account in the file, [onBack] once it is
/// connected.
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

  /// The space without a file: the step that says so is on screen.
  SyncSpace? _empty;

  /// Counts the ways out of a consent in progress: an answer that comes after one is dropped.
  var _attempt = 0;

  Future<void> _connect() async {
    if (_busy != null) return;
    final attempt = ++_attempt;
    setState(() {
      _busy = _Busy.consent;
      _error = null;
    });
    final result = await GetIt.I<SyncResumeRepository>().connectDrive();
    if (!mounted || attempt != _attempt) return;
    setState(() {
      _busy = null;
      _empty = switch (result) {
        Ok(value: EmptySpace(:final space)) => space,
        // Backing out of Google's page stays where it was.
        Err(failure: CancelledFailure()) => _empty,
        _ => null,
      };
      _error = switch (result) {
        Ok() || Err(failure: CancelledFailure()) => null,
        Err(:final failure) => _why(failure),
      };
    });
    switch (result) {
      case Ok(value: LockedSpace(:final open)):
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
        if (opened case final space? when paired && mounted) await _resume(space);
      case Ok(value: final OpenSpace space):
        await _resume(space);
      case Ok(value: EmptySpace()) || Err():
    }
  }

  /// Saves the space, then its first cycle: the Accounts take the place of the onboarding as they arrive.
  Future<void> _resume(OpenSpace space) async {
    setState(() => _busy = _Busy.accounts);
    if (await space.resume() case Err(:final failure)) {
      if (!mounted) return;
      return setState(() {
        _busy = null;
        _error = _why(failure);
      });
    }
    await GetIt.I<SettingsSyncControl>().syncNow();
    final coming = await GetIt.I<SyncResumeRepository>().hasSyncedAccounts();
    if (mounted && !coming) widget.onBack();
  }

  String _why(Failure failure) => switch (failure) {
    PlainSettingsFailure() => context.t.onboarding.resumePlain,
    NewerSettingsFailure() => context.t.onboarding.resumeNewer,
    IntegrityFailure() => context.t.onboarding.resumeDamaged,
    _ => spaceConnectError(context, failure),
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
    final t = context.t.onboarding;
    final empty = _empty;
    return PostinoFadeThrough(
      transitionKey: empty == null,
      child: OnboardingStep(
        title: empty == null ? t.resumeTitle : t.emptyTitle,
        message: empty == null ? t.resumeBody : t.emptyBody(address: empty.address),
        banner: SyncSpaceProgress(
          progress: switch (_busy) {
            _Busy.consent => context.t.impostazioni.syncBusy,
            _Busy.accounts => t.resumeAccounts,
            null => null,
          },
          error: _error,
        ),
        action: PostinoButton(
          key: const ValueKey('onboarding-connect-drive'),
          label: empty == null ? t.resumeDrive : t.emptyRetry,
          size: PostinoButtonSize.lg,
          autofocus: true,
          onPressed: _connect,
        ),
        onBack: _back,
      ),
    );
  }
}
