import 'package:flutter/widgets.dart';

import '../../../design_system/design_system.dart';
import '../../../i18n/strings.g.dart';

/// Under the form of a Regola (#444): what is running or went wrong, and the buttons. While [busy] only «Annulla» works.
class const RuleFormFooter({
  super.key,

  /// What the Regola becomes on the Provider.
  required final String note,

  /// Another Regola may keep this one from acting; null if none does.
  required final ({String title, String message})? warning,
  required final String? busy,
  required final ({String title, String message})? error,

  /// Null for a new Regola.
  required final VoidCallback? onDelete,
  required final VoidCallback onCancel,
  required final VoidCallback onSave,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final t = context.t.regole;
    final idle = busy == null;
    return Padding(
      padding: const EdgeInsets.fromLTRB(PostinoSpacing.s4, PostinoSpacing.s6, PostinoSpacing.s4, 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: PostinoSpacing.s4,
        children: [
          PostinoSelectable(
            child: Text(note, style: PostinoText.preview.copyWith(color: context.pc.inkMuted)),
          ),
          if (warning case final w?)
            PostinoBanner(
              key: const ValueKey('rule-stops'),
              tone: PostinoBannerTone.warning,
              title: w.title,
              message: w.message,
              spaced: false,
            ),
          if (busy case final busy?)
            PostinoBanner(
              key: const ValueKey('rule-busy'),
              tone: PostinoBannerTone.info,
              title: busy,
              leading: PostinoSpinner(label: busy),
              spaced: false,
            ),
          if (error case final e?)
            PostinoBanner(
              key: const ValueKey('rule-error'),
              tone: PostinoBannerTone.danger,
              title: e.title,
              message: e.message,
              spaced: false,
            ),
          PostinoDialogActions(
            children: [
              if (onDelete != null)
                PostinoButton(
                  key: const ValueKey('rule-delete'),
                  label: t.remove,
                  variant: PostinoButtonVariant.ghost,
                  onPressed: idle ? onDelete : null,
                ),
              PostinoButton(label: t.cancel, variant: PostinoButtonVariant.ghost, onPressed: onCancel),
              PostinoButton(key: const ValueKey('rule-save'), label: t.save, onPressed: idle ? onSave : null),
            ],
          ),
        ],
      ),
    );
  }
}
