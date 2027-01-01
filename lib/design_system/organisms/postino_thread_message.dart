// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';

import '../atoms/postino_avatar.dart';
import '../atoms/postino_focus_ring.dart';
import '../atoms/postino_reveal.dart';
import '../molecules/postino_attachment_chip.dart';
import '../molecules/postino_message_detail.dart';
import '../molecules/postino_message_details_panel.dart';
import '../molecules/postino_message_recipients.dart';
import '../molecules/postino_quote.dart';
import '../molecules/postino_quote_toggle.dart';
import '../tokens/postino_theme.dart';
import '../tokens/postino_tokens.dart';

// The detail rows stay where consumers of the message find them.
export '../molecules/postino_message_detail.dart' show PostinoMessageDetail;

/// One message of a Conversazione. Collapsed: avatar 32, sender, one line of [preview], time, at least 48 high.
/// Expanded: avatar 40, sender and its [address], [recipients] (a tap opens the [details]), time,
/// then the [notices] (Banner…), the [body], the [signature] and the [quote] folded behind «…»
/// ([quoteLabel] for screen readers; a tap shows it, another hides it), and last the [attachments]. A tap on the header toggles,
/// in `duration-thread-expand` with `easing-emphasized-decelerate`. The details and the quote open and close with a
/// fade in `duration-thread-expand`, the notices in `duration-snackbar` (#283).
class const PostinoThreadMessage({
  super.key,

  /// Nome del mittente, mostrato nell'intestazione.
  required final String sender,

  /// Already formatted, like the list's.
  required final String time,

  /// Anteprima di una riga, mostrata quando il messaggio è compresso.
  required final String preview,

  /// Vero se il messaggio è espanso e mostra corpo e allegati.
  required final bool expanded,

  /// Chiamato al tocco sull'intestazione, per espandere o comprimere il messaggio.
  required final VoidCallback onToggle,

  /// Shown only when expanded: a `PostinoMessageBody`.
  required final Widget body,

  /// “a me”, under the sender when expanded; with [details] it opens them.
  final String? recipients,

  /// Dettagli del messaggio (mittente, destinatari, data) mostrati aprendo i destinatari.
  final List<PostinoMessageDetail> details = const [],

  /// Under the header, above the body: a Banner for blocked images…
  final List<Widget> notices = const [],

  /// Vero se il messaggio non è ancora letto.
  final bool unread = false,

  /// «Non letto»: read by screen readers before the header of an [unread] message.
  final String? unreadLabel,

  /// Beside the sender when expanded, in `ink-muted`, and the Avatar's tint; null when [sender] is already the address.
  final String? address,

  /// Under the body, in `body-quote` `ink-muted` (`PostinoMessageBody.quiet`, `PostinoHtmlCard.quiet`).
  final Widget? signature,

  /// The quoted text (and a signature seen before), hidden until «…» is tapped.
  final Widget? quote,

  /// Etichetta letta dagli screen reader per il pulsante che mostra il testo citato.
  final String quoteLabel = '',

  /// At the bottom, wrapping.
  final List<PostinoAttachmentChip> attachments = const [],

  /// After the time, in the header: a `PostinoMenu` of the message's actions, say. Out of the selection.
  final Widget? actions,
}) extends StatefulWidget {
  /// Crea un messaggio di una conversazione: compresso come riga, oppure espanso con i dettagli.
  this;

  @override
  State<PostinoThreadMessage> createState() => _PostinoThreadMessageState();
}

class _PostinoThreadMessageState() extends State<PostinoThreadMessage> {
  bool _details = false;

  /// The content keeps its State and focus when AnimatedSize comes or goes with reduced motion.
  final _content = GlobalKey();

  /// The quote shown: per message, in memory.
  bool _quote = false;

  @override
  Widget build(BuildContext context) {
    final c = context.pc;
    final w = widget;
    final expanded = w.expanded;
    final avatar = expanded ? PostinoSize.avatarMd : PostinoSize.controlSm;
    final recipients = w.recipients;
    final wrap = MediaQuery.textScalerOf(context).scale(1) > 1;
    final radius = expanded ? const BorderRadius.all(Radius.circular(PostinoRadius.sm)) : BorderRadius.zero;
    final tap = InkWell(
      onTap: w.onToggle,
      // Expanded: the highlight gets room via s2 inside; the outer padding gives it back, so content stays aligned.
      borderRadius: radius,
      child: PostinoFocusRing(
        inset: true,
        borderRadius: radius,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: PostinoSize.touchTargetAndroid),
          child: Padding(
            padding: expanded
                ? const EdgeInsets.all(PostinoSpacing.s2)
                : const EdgeInsets.symmetric(horizontal: PostinoSpacing.s4, vertical: PostinoSpacing.s3),
            child: Row(
              crossAxisAlignment: expanded ? CrossAxisAlignment.start : CrossAxisAlignment.center,
              spacing: PostinoSpacing.s3,
              children: [
                PostinoAvatar(name: w.sender, address: w.address ?? w.sender, size: avatar),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _TextHit(
                        enabled: expanded,
                        child: Text.rich(
                          TextSpan(
                            children: [
                              TextSpan(text: w.sender),
                              if (expanded && w.address != null)
                                TextSpan(
                                  text: ' ${w.address}',
                                  style: PostinoText.caption.copyWith(color: c.inkMuted),
                                ),
                            ],
                          ),
                          maxLines: wrap ? null : 1,
                          overflow: wrap ? TextOverflow.visible : TextOverflow.ellipsis,
                          style: PostinoText.sender.copyWith(color: c.ink),
                        ),
                      ),
                      if (!expanded)
                        Text(
                          w.preview,
                          maxLines: wrap ? null : 1,
                          overflow: wrap ? TextOverflow.visible : TextOverflow.ellipsis,
                          style: PostinoText.preview.copyWith(color: c.inkMuted),
                        )
                      else if (recipients != null)
                        PostinoMessageRecipients(
                          label: recipients,
                          open: _details,
                          onTap: w.details.isEmpty ? null : () => setState(() => _details = !_details),
                        ),
                    ],
                  ),
                ),
                Padding(
                  padding: EdgeInsets.only(top: expanded ? PostinoSpacing.s0_5 : 0),
                  child: _TextHit(
                    enabled: expanded,
                    child: Text(w.time, style: PostinoText.meta.copyWith(color: c.inkSubtle)),
                  ),
                ),
                if (w.actions case final actions?) SelectionContainer.disabled(child: actions),
              ],
            ),
          ),
        ),
      ),
    );
    // For screen readers the header is the message's toggle: a button with its expanded state, and
    // the focused node, so it carries the details action too.
    final header = Semantics(
      container: true,
      button: true,
      expanded: expanded,
      label: w.unread ? w.unreadLabel : null,
      customSemanticsActions: expanded && w.details.isNotEmpty
          ? {CustomSemanticsAction(label: w.recipients ?? ''): () => setState(() => _details = !_details)}
          : null,
      child: tap,
    );
    return Semantics(
      container: true,
      child: DecoratedBox(
        decoration: BoxDecoration(
          border: Border(top: BorderSide(color: c.borderSubtle)),
        ),
        // ponytail: AnimatedSize cannot take a zero duration (it would relayout inside its own layout), so with
        // reduced motion it is left out, as in PostinoReveal.
        child: _sized(
          context,
          KeyedSubtree(
            key: _content,
            child: expanded
                ? Padding(
                    padding: const EdgeInsets.fromLTRB(
                      PostinoSpacing.s2,
                      PostinoSpacing.s2,
                      PostinoSpacing.s2,
                      PostinoSpacing.s4,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        header,
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: PostinoSpacing.s2),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              // Details, notices and quote open and close with a fade (#283).
                              PostinoReveal(
                                duration: PostinoMotion.threadExpand,
                                child: _details && w.details.isNotEmpty ? PostinoMessageDetailsPanel(w.details) : null,
                              ),
                              PostinoReveal(
                                child: w.notices.isEmpty
                                    ? null
                                    : Padding(
                                        padding: const EdgeInsets.symmetric(vertical: PostinoSpacing.s2),
                                        child: Column(
                                          crossAxisAlignment: CrossAxisAlignment.stretch,
                                          spacing: PostinoSpacing.s3,
                                          children: w.notices,
                                        ),
                                      ),
                              ),
                              // Body, signature and quote are nodes of their own: read after the header and the notices.
                              Padding(
                                padding: const EdgeInsets.only(top: PostinoSpacing.s2),
                                child: Semantics(container: true, child: w.body),
                              ),
                              if (w.signature case final signature?)
                                Padding(
                                  padding: const EdgeInsets.only(top: PostinoSpacing.s4),
                                  child: Semantics(container: true, child: signature),
                                ),
                              if (w.quote case final quote?) ...[
                                Padding(
                                  padding: const EdgeInsets.only(top: PostinoSpacing.s2),
                                  child: PostinoQuoteToggle(
                                    label: w.quoteLabel,
                                    open: _quote,
                                    onTap: () => setState(() => _quote = !_quote),
                                  ),
                                ),
                                PostinoReveal(
                                  duration: PostinoMotion.threadExpand,
                                  child: _quote ? Semantics(container: true, child: PostinoQuote(quote)) : null,
                                ),
                              ],
                              if (w.attachments.isNotEmpty)
                                Padding(
                                  padding: const EdgeInsets.only(top: PostinoSpacing.s4),
                                  child: Wrap(
                                    spacing: PostinoSpacing.s2,
                                    runSpacing: PostinoSpacing.s2,
                                    children: w.attachments,
                                  ),
                                ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  )
                // A collapsed message is a tap-to-expand control, like a list row.
                : SelectionContainer.disabled(child: header),
          ),
        ),
      ),
    );
  }

  Widget _sized(BuildContext context, Widget child) => MediaQuery.disableAnimationsOf(context)
      ? child
      : AnimatedSize(
          duration: PostinoMotion.threadExpand,
          curve: PostinoMotion.emphasizedDecelerate,
          alignment: Alignment.topCenter,
          child: child,
        );
}

/// Text in an expanded header: a tap on it does not collapse the message (the SelectionArea takes
/// it: a click places the caret, a double click picks a word, a drag selects); the avatar and the
/// empty space around it still collapse.
class const _TextHit({required final bool enabled, required final Widget child}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) =>
      enabled ? GestureDetector(onTap: () {}, excludeFromSemantics: true, child: child) : child;
}
