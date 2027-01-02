import 'package:flutter/widgets.dart';

import '../../../core/domain/account.dart';
import '../../../core/domain/result.dart';
import '../../../core/domain/rules/rule_saved.dart';
import '../../../core/presentation/rules/rule_failure_text.dart';
import '../../../core/presentation/rules/rule_texts.dart';
import '../../../core/presentation/rules/rules_consent.dart';
import '../../../design_system/design_system.dart';
import '../../../i18n/strings.g.dart';
import 'rule_write.dart';

/// Above the list of the Regole (#444): how its latest reading went ([listed]: whether there is a list to show), and
/// the latest write, for a form left before it ended too.
class const RulesBanners({
  super.key,
  required final Result<void>? read,

  /// Whether the list is being read again.
  required final bool reading,
  required final bool listed,
  required final RuleWrite? write,
  required final Result<RuleSaved>? written,
  required final ProviderKind provider,
  required final VoidCallback onRetry,

  /// Asks for the permission without which not even the list can be read (Outlook); null while it is asked.
  required final VoidCallback? onAllow,

  /// Why the permission did not come, when the user cannot just try again.
  required final Failure? refused,

  /// Asks where the service for the Regole is (IMAP).
  required final VoidCallback onServer,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final t = context.t.regole;
    final texts = RuleTexts.of(context.t, provider);
    Widget banner(
      String key,
      PostinoBannerTone tone,
      String title,
      String? message, {
      bool retry = false,
      bool server = false,
    }) => Padding(
      padding: const EdgeInsets.fromLTRB(PostinoSpacing.s4, PostinoSpacing.s4, PostinoSpacing.s4, 0),
      child: PostinoBanner(
        key: ValueKey(key),
        tone: tone,
        title: title,
        message: message,
        leading: message == null
            ? PostinoSpinner(label: title)
            : retry && reading
            ? PostinoSpinner(label: t.loading)
            : null,
        actionLabel: retry ? t.retry : null,
        onAction: retry ? onRetry : null,
        secondaryActionLabel: server ? t.serverEnter : null,
        onSecondaryAction: server ? onServer : null,
        spaced: false,
      ),
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ?switch (read) {
          Err(failure: OfflineFailure()) => banner(
            'rules-offline',
            PostinoBannerTone.offline,
            t.offlineTitle,
            listed ? texts.offline : texts.offlineEmpty,
            retry: true,
          ),
          Err(failure: RulesScopeFailure()) => Padding(
            padding: const EdgeInsets.fromLTRB(PostinoSpacing.s4, PostinoSpacing.s4, PostinoSpacing.s4, 0),
            child: rulesConsentBanner(
              context,
              key: const ValueKey('rules-consent'),
              provider: provider,
              refused: refused,
              onAllow: onAllow,
            ),
          ),
          Err(:final failure) => banner(
            'rules-failed',
            PostinoBannerTone.warning,
            failure is RulesServerFailure ? t.serverFailedTitle : t.loadFailedTitle,
            listed
                ? t.loadFailedBody(reason: ruleFailureText(context.t, provider, failure))
                : ruleFailureText(context.t, provider, failure),
            retry: true,
            // A login refused is not a matter of address; the row under the list changes it all the same.
            server: failure is RulesServerFailure && failure.problem != RulesServerProblem.login,
          ),
          _ => null,
        },
        if (write case final write?)
          ...switch (written) {
            null => [banner('rule-writing', PostinoBannerTone.info, write.doing, null)],
            Err(:final failure) => [
              banner(
                'rule-write-failed',
                PostinoBannerTone.danger,
                write.failedTitle,
                ruleFailureText(context.t, provider, failure),
              ),
            ],
            Ok(:final value) => [
              if (value.oldKept) banner('rule-old-kept', PostinoBannerTone.warning, t.oldKeptTitle, t.oldKeptBody),
              if (value.mailFailed)
                banner('rule-mail-failed', PostinoBannerTone.warning, t.mailFailedTitle, t.mailFailedBody),
            ],
          },
      ],
    );
  }
}
