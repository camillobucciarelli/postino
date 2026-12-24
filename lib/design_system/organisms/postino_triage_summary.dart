import 'package:flutter/widgets.dart';

import '../atoms/postino_button.dart';
import '../atoms/postino_icon.dart';
import '../atoms/postino_selectable.dart';
import '../tokens/postino_icons.dart';
import '../tokens/postino_swipe_tone.dart';
import '../tokens/postino_theme.dart';
import '../tokens/postino_tokens.dart';

/// How many Conversazioni an Azione took; without `tone`, what is not an Azione (Saltate).
typedef PostinoTriageCount = ({PostinoIconData icon, PostinoSwipeTone? tone, String label, int count});

/// The end of the Sessione di smistamento (TriageSummary): the check, [title], a line of [body], the counts of what
/// was used and the way back. Calm: no confetti.
class const PostinoTriageSummary({
  super.key,

  /// Titolo («Fatto per oggi»).
  required final String title,

  /// Quante e in quanto tempo.
  final String? body,

  /// I conteggi, solo delle Azioni usate.
  required final List<PostinoTriageCount> counts,

  /// Nome del pulsante che torna alla posta.
  required final String doneLabel,

  /// Torna alla posta.
  required final VoidCallback onDone,
}) extends StatelessWidget {
  /// Crea il riepilogo.
  this;

  @override
  Widget build(BuildContext context) {
    final c = context.pc;
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: PostinoSpacing.s6, vertical: PostinoSpacing.s10),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 320),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisSize: MainAxisSize.min,
            spacing: PostinoSpacing.s5,
            children: [
              PostinoSelectable(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  spacing: PostinoSpacing.s2,
                  children: [
                    Container(
                      width: PostinoSpacing.s16,
                      height: PostinoSpacing.s16,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(color: c.surfaceSelected, shape: BoxShape.circle),
                      child: PostinoIcon(PostinoIcons.check, size: 30, color: c.brand),
                    ),
                    Text(
                      title,
                      textAlign: TextAlign.center,
                      style: PostinoText.display.copyWith(color: c.ink),
                    ),
                    if (body case final b?)
                      Text(
                        b,
                        textAlign: TextAlign.center,
                        style: PostinoText.preview.copyWith(color: c.inkMuted),
                      ),
                    const SizedBox(height: PostinoSpacing.s2),
                    for (final n in counts) _Count(n),
                  ],
                ),
              ),
              PostinoButton(
                key: const ValueKey('triage-done'),
                label: doneLabel,
                onPressed: onDone,
                size: PostinoButtonSize.lg,
                autofocus: true,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class const _Count(final PostinoTriageCount count) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final c = context.pc;
    final (background, foreground) = switch (count.tone) {
      final tone? => c.swipe(tone),
      null => (c.swipeNeutralBg, c.swipeFgIdle),
    };
    return MergeSemantics(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: PostinoSpacing.s2),
        decoration: BoxDecoration(
          border: Border(bottom: BorderSide(color: c.borderSubtle)),
        ),
        child: Row(
          spacing: PostinoSpacing.s3,
          children: [
            Container(
              width: 28,
              height: 28,
              alignment: Alignment.center,
              decoration: BoxDecoration(color: background, shape: BoxShape.circle),
              child: PostinoIcon(count.icon, size: PostinoSize.iconSm, color: foreground),
            ),
            Expanded(
              child: Text(count.label, style: PostinoText.subjectRead.copyWith(color: c.ink)),
            ),
            Text('${count.count}', style: PostinoText.subject.copyWith(color: c.ink)),
          ],
        ),
      ),
    );
  }
}
