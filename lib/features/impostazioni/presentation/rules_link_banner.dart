import 'package:flutter/widgets.dart';

import '../../../core/domain/account.dart';
import '../../../core/domain/result.dart';
import '../../../core/domain/rules/rules_status.dart';
import '../../../core/presentation/rules/rule_failure_text.dart';
import '../../../design_system/design_system.dart';
import '../../../i18n/strings.g.dart';

/// Above the list of an IMAP Account (#446), when the server does not run the Regole of Postino or cannot take new
/// ones: why, and «Riattiva» ([onActivate]) only where it helps. [failure]: why the latest
/// «Riattiva» did nothing. Nothing at all while the Regole run.
class const RulesLinkBanner({
  super.key,
  required final RulesStatus status,

  /// Whether there are Regole of Postino on the server.
  required final bool hasRules,
  required final ProviderKind provider,
  required final bool activating,
  required final Failure? failure,
  required final VoidCallback onActivate,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final t = context.t.regole;
    final banners = [
      if (failure case final f?)
        PostinoBanner(
          key: const ValueKey('rules-activate-failed'),
          tone: PostinoBannerTone.danger,
          title: t.activateFailedTitle,
          // A yes that the script of now did not get: here there is no Regola to save again.
          message: f is RulesConfirmFailure ? t.activateChanged : ruleFailureText(context.t, provider, f),
          spaced: false,
        ),
      ?switch (status.link) {
        RulesLink.on || RulesLink.confirm => null,
        RulesLink.off => PostinoBanner(
          key: const ValueKey('rules-off'),
          tone: PostinoBannerTone.warning,
          title: t.offTitle,
          message: status.foreign ? t.offBodyElsewhere : t.offBody,
          // The button stays, and keeps the focus.
          leading: activating ? PostinoSpinner(label: t.activating) : null,
          actionLabel: t.offAction,
          onAction: onActivate,
          spaced: false,
        ),
        RulesLink.blocked => PostinoBanner(
          key: const ValueKey('rules-blocked'),
          tone: PostinoBannerTone.warning,
          title: hasRules ? t.offTitle : t.blockedTitle,
          message: [
            if (hasRules) t.blockedIdle,
            switch (status.obstacle) {
              RulesObstacle.noInclude => t.blockedNoInclude,
              RulesObstacle.unreadableScript || null => t.blockedUnreadable,
            },
          ].join(' '),
          spaced: false,
        ),
        RulesLink.unreadable => PostinoBanner(
          key: const ValueKey('rules-unreadable'),
          tone: PostinoBannerTone.warning,
          title: t.unreadableTitle,
          message: t.unreadableBody,
          spaced: false,
        ),
      },
    ];
    if (banners.isEmpty) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.fromLTRB(PostinoSpacing.s4, PostinoSpacing.s4, PostinoSpacing.s4, 0),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, spacing: PostinoSpacing.s4, children: banners),
    );
  }
}
