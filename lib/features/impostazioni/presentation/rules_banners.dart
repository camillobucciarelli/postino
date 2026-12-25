import 'package:flutter/widgets.dart';

import '../../../core/domain/result.dart';
import '../../../core/domain/rules/rule_saved.dart';
import '../../../design_system/design_system.dart';
import '../../../i18n/strings.g.dart';
import 'rule_failure_text.dart';
import 'rule_write.dart';

/// Above the list of the Regole (#444): how its latest reading went ([listed]: whether there is a list to show), and
/// the latest write, for a form left before it ended too.
class const RulesBanners({
  super.key,
  required final Result<void>? read,
  required final bool listed,
  required final RuleWrite? write,
  required final Result<RuleSaved>? written,
  required final VoidCallback onRetry,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final t = context.t.regole;
    Widget banner(String key, PostinoBannerTone tone, String title, String? message, {bool retry = false}) => Padding(
      padding: const EdgeInsets.fromLTRB(PostinoSpacing.s4, PostinoSpacing.s4, PostinoSpacing.s4, 0),
      child: PostinoBanner(
        key: ValueKey(key),
        tone: tone,
        title: title,
        message: message,
        leading: message == null ? PostinoSpinner(label: title) : null,
        actionLabel: retry ? t.retry : null,
        onAction: retry ? onRetry : null,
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
            listed ? t.offlineBody : t.offlineEmptyBody,
            retry: true,
          ),
          Err(:final failure) => banner(
            'rules-failed',
            PostinoBannerTone.warning,
            t.loadFailedTitle,
            listed
                ? t.loadFailedBody(reason: ruleFailureText(context.t, failure))
                : ruleFailureText(context.t, failure),
            retry: true,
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
                ruleFailureText(context.t, failure),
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
