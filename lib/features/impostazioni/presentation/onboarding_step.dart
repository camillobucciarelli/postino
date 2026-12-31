import 'package:flutter/widgets.dart';

import '../../../design_system/design_system.dart';
import '../../../i18n/strings.g.dart';
import 'escape_to_go_back.dart';

/// A step of the onboarding after the welcome: [banner] opens over [action]; «Indietro», Esc and the system's Indietro
/// go to the step before. The focus starts on [action], or on «Indietro» with [focusBack].
class const OnboardingStep({
  super.key,
  required final String title,
  required final String message,
  required final Widget action,
  required final VoidCallback onBack,
  final Widget? banner,
  final bool focusBack = false,

  /// [action] is a list of rows, which reaches both edges.
  final bool actionEdgeToEdge = false,

  /// What the way back says; «Indietro» by default.
  final String? backLabel,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => PopScope(
    canPop: false,
    onPopInvokedWithResult: (popped, _) {
      if (!popped) onBack();
    },
    child: EscapeToGoBack(
      onBack: onBack,
      child: PostinoOnboardingLayout(
        title: title,
        message: message,
        error: banner,
        primaryAction: action,
        actionEdgeToEdge: actionEdgeToEdge,
        secondaryAction: PostinoButton(
          key: const ValueKey('onboarding-back'),
          label: backLabel ?? context.t.onboarding.back,
          variant: PostinoButtonVariant.ghost,
          autofocus: focusBack,
          onPressed: onBack,
        ),
      ),
    ),
  );
}
