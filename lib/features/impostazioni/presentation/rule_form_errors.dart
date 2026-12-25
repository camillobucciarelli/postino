import 'package:flutter/widgets.dart';

import '../../../design_system/design_system.dart';

/// Why the form of a Regola cannot be saved, by field and by section; null where it can.
typedef RuleFormErrors = ({String? from, String? to, String? subject, String? conditions, String? actions});

/// Nothing to say.
const RuleFormErrors noRuleErrors = (from: null, to: null, subject: null, conditions: null, actions: null);

/// What a section lacks, announced by the screen reader.
class const RuleSectionError({super.key, required final String message}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(PostinoSpacing.s4, PostinoSpacing.s2, PostinoSpacing.s4, 0),
    child: Semantics(
      container: true,
      liveRegion: true,
      child: PostinoSelectable(
        child: Text(message, style: PostinoText.caption.copyWith(color: context.pc.danger)),
      ),
    ),
  );
}
