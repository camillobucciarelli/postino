import 'package:flutter/widgets.dart';
import 'package:get_it/get_it.dart';
import 'package:signals_flutter/signals_flutter.dart';

import '../../../core/domain/settings_repository.dart';
import '../../../core/domain/sync_space.dart';
import '../../../core/presentation/sync_space_name.dart';
import '../../../design_system/design_system.dart';
import '../../../i18n/strings.g.dart';
import 'account_choices.dart';

/// The screen the welcome opens on [space], the active one, or null to connect one; `onBack` returns to the welcome.
typedef OnboardingSpaceStep = Widget Function(SyncSpace? space, VoidCallback onBack);

/// The welcome of a device without Accounts: the Providers, «Uso già Postino» (or the active Spazio di sincronizzazione,
/// ADR 0026) and «Segnala un problema».
class const OnboardingWelcome({
  super.key,
  required final VoidCallback onReportProblem,
  required final OnboardingSpaceStep spaceStep,
}) extends StatefulWidget {
  @override
  State<OnboardingWelcome> createState() => _OnboardingWelcomeState();
}

class _OnboardingWelcomeState() extends State<OnboardingWelcome> {
  late final _space = streamSignal(() => GetIt.I<SettingsRepository>().watchSyncSpace());

  /// The step on screen, null for the welcome: the space it opened on, which connecting or disconnecting changes only
  /// for the welcome.
  ({SyncSpace? space})? _open;

  @override
  void dispose() {
    _space.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => SignalBuilder(
    builder: (context) => PostinoFadeThrough(
      transitionKey: _open == null,
      child: switch (_open) {
        final open? => widget.spaceStep(open.space, () => setState(() => _open = null)),
        null => _welcome(context, _space.value.value),
      },
    ),
  );

  Widget _welcome(BuildContext context, SyncSpace? space) => PostinoOnboardingLayout(
    title: context.t.appTitle,
    message: context.t.onboarding.body,
    // Once the Account exists the gate shows the Posta: nothing to do on connection.
    // Never from a dialog opened first (after a crash): the keys would act behind it.
    primaryAction: AccountChoices(autofocus: ModalRoute.isCurrentOf(context) ?? true),
    secondaryAction: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        PostinoButton(
          key: const ValueKey('onboarding-space'),
          label: space == null
              ? context.t.onboarding.resume
              : context.t.onboarding.spaceActive(space: syncSpaceName(context, space)),
          variant: PostinoButtonVariant.ghost,
          onPressed: () => setState(() => _open = (space: space)),
        ),
        // Without an Account the Impostazioni and the drawer are out of reach: this is the way to report (#117).
        PostinoButton(
          label: context.t.segnalazione.action,
          variant: PostinoButtonVariant.ghost,
          onPressed: widget.onReportProblem,
        ),
      ],
    ),
  );
}
