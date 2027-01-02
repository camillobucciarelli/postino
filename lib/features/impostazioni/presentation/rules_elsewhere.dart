import 'package:flutter/widgets.dart';

import '../../../design_system/design_system.dart';
import '../../../i18n/strings.g.dart';

/// The one row for the rules that another program wrote on the server of an IMAP Account (#446): Postino does not
/// interpret them, so it says only that they are there.
class const RulesElsewhere({super.key}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final t = context.t.regole;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        PostinoSettingsItem(key: const ValueKey('rules-elsewhere'), title: t.elsewhereRule, onTap: null),
        Padding(
          padding: const EdgeInsets.fromLTRB(PostinoSpacing.s4, PostinoSpacing.s2, PostinoSpacing.s4, 0),
          child: PostinoSelectable(
            child: Text(t.elsewhereBody, style: PostinoText.preview.copyWith(color: context.pc.inkMuted)),
          ),
        ),
      ],
    );
  }
}
