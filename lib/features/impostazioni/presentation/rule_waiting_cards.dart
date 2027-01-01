import 'package:flutter/widgets.dart';

import '../../../design_system/design_system.dart';
import '../../../i18n/strings.g.dart';

/// In the form opened from the Sessione di smistamento (#447), how many cards still to do the Regola takes as it is
/// now.
class const RuleWaitingCards({super.key, required final int count}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final t = context.t.smistamento.rule;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: PostinoSpacing.s4),
      child: PostinoSelectable(
        child: Text(
          count == 0 ? t.noCards : t.cards(n: count),
          key: const ValueKey('rule-waiting'),
          style: PostinoText.preview.copyWith(color: context.pc.ink),
        ),
      ),
    );
  }
}
