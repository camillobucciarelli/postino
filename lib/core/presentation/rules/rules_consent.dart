import 'package:flutter/widgets.dart';

import '../../../design_system/design_system.dart';
import '../../../i18n/strings.g.dart';
import '../../domain/account.dart';
import '../../domain/result.dart';
import 'rule_failure_text.dart';

/// Why the permission for the Regole did not come ([allowed] answers «Consenti»), when the user cannot just try again.
/// Backing out leaves the page as it was, and so does an Account removed meanwhile.
Failure? rulesRefusal(Result<void> allowed) => switch (allowed) {
  Ok() ||
  Err(failure: CancelledFailure() || RulesScopeFailure() || MissingPermissionFailure() || NotFoundFailure()) => null,
  Err(:final failure) => failure,
};

/// The permission without which not even the list of the Regole can be read (Outlook): what it is for, or why it was
/// [refused], and «Consenti» ([onAllow]; null while it is asked).
PostinoBanner rulesConsentBanner(
  BuildContext context, {
  required Key key,
  required ProviderKind provider,
  required Failure? refused,
  required VoidCallback? onAllow,
}) {
  final t = context.t.regole;
  return PostinoBanner(
    key: key,
    tone: refused == null ? PostinoBannerTone.info : PostinoBannerTone.warning,
    title: t.consentTitle,
    message: switch (refused) {
      final f? => ruleFailureText(context.t, provider, f),
      null => t.consentBody,
    },
    actionLabel: t.consentAction,
    onAction: onAllow,
    spaced: false,
  );
}
