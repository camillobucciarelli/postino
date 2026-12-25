import 'package:flutter/widgets.dart';

import '../../../core/domain/sync_space.dart';
import 'onboarding_resume.dart';
import 'onboarding_space_status.dart';

/// The Spazio di sincronizzazione in the onboarding, where the Impostazioni are out of reach (ADR 0026): the steps of
/// «Uso già Postino» without a space, the active [space] with «Scollega» otherwise. [onBack] returns to the welcome.
class const OnboardingSpace({super.key, required final SyncSpace? space, required final VoidCallback onBack})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) => switch (space) {
    final space? => OnboardingSpaceStatus(space: space, onBack: onBack),
    null => OnboardingResume(onBack: onBack),
  };
}
