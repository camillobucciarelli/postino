// ignore: deprecated_member_use
import 'package:flutter/material.dart';

import '../atoms/postino_account_mark.dart';
import '../atoms/postino_avatar.dart';
import '../atoms/postino_icon.dart';
import '../molecules/postino_attachment_chip.dart';
import '../tokens/postino_swipe_tone.dart';
import '../tokens/postino_theme.dart';
import '../tokens/postino_tokens.dart';

/// The face of a card of the Sessione di smistamento (TriageCard): the Account's band, the sender, the subject, the
/// first lines and the attachments, with [moreLabel] always in view under them. While dragged ([stamp]) it dims under
/// the Azione's stamp, neutral until [armed]. Text that does not fit scrolls inside the card.
/// It only draws: `PostinoTriageDeck` moves it, opens it and speaks for it.
class const PostinoTriageCard({
  super.key,

  /// Colore e iniziale dell'Account.
  required final PostinoAccountRef account,

  /// Nome dell'Account, sempre scritto: il colore non è mai l'unico segnale.
  required final String accountName,

  /// Data o ora dell'ultimo messaggio, già formattata.
  required final String time,

  /// Mittente.
  required final String sender,

  /// Indirizzo del mittente, se diverso dal nome; dà la tinta dell'Avatar.
  final String? address,

  /// Oggetto, al massimo due righe.
  required final String subject,

  /// Prime righe del messaggio.
  final String preview = '',

  /// Quanti messaggi ha la Conversazione, a parole; nullo se è uno.
  final String? countLabel,

  /// Nome e dimensione degli allegati.
  final List<({String name, String size})> attachments = const [],

  /// L'invito ad aprire la Conversazione («Tocca per leggere tutto»).
  required final String moreLabel,

  /// L'Azione verso cui si trascina, se si trascina.
  final PostinoSwipeAction? stamp,

  /// Se il rilascio eseguirebbe l'Azione.
  final bool armed = false,
}) extends StatelessWidget {
  /// Crea la scheda.
  this;

  @override
  Widget build(BuildContext context) {
    final c = context.pc;
    final action = stamp;
    final (tone, onTone) = action != null && armed ? c.swipe(action.tone) : (c.swipeNeutralBg, c.swipeFgIdle);
    const radius = BorderRadius.all(Radius.circular(PostinoRadius.xl));
    return SelectionContainer.disabled(
      child: Material(
        color: c.surfaceRaised,
        elevation: action == null ? PostinoElevation.e2 : PostinoElevation.e3,
        clipBehavior: Clip.antiAlias,
        shape: RoundedRectangleBorder(
          borderRadius: radius,
          side: action == null
              ? BorderSide(color: c.borderSubtle)
              : BorderSide(color: armed ? tone : c.borderStrong, width: 2),
        ),
        child: Stack(
          alignment: Alignment.center,
          children: [
            Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _Band(account: account, name: accountName, time: time),
                Expanded(
                  // Under the stamp, while the finger drags, the message is only its backdrop (the design system dims it
                  // to 45%, below AA): nothing to read there, for the screen reader either.
                  child: ExcludeSemantics(
                    excluding: action != null,
                    child: Opacity(opacity: action == null ? 1 : .45, child: _body(context, c)),
                  ),
                ),
              ],
            ),
            if (action != null) _Stamp(action: action, background: tone, foreground: onTone),
          ],
        ),
      ),
    );
  }

  Widget _body(BuildContext context, PostinoColors c) {
    final large = MediaQuery.textScalerOf(context).scale(1) > 1.5;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Expanded(
          // It takes the vertical drag only when the text does not fit: else the card has it.
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(PostinoSpacing.s4),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: PostinoSpacing.s3,
              children: [
                Row(
                  spacing: PostinoSpacing.s3,
                  children: [
                    PostinoAvatar(name: sender, address: address ?? sender),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(sender, style: PostinoText.sender.copyWith(color: c.ink)),
                          if (address case final a?) Text(a, style: PostinoText.caption.copyWith(color: c.inkMuted)),
                        ],
                      ),
                    ),
                  ],
                ),
                Text(
                  subject,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: PostinoText.sheetTitle.copyWith(color: c.ink),
                ),
                if (countLabel case final n?) Text(n, style: PostinoText.meta.copyWith(color: c.inkMuted)),
                if (preview.isNotEmpty)
                  Text(
                    preview,
                    maxLines: large ? 2 : 5,
                    overflow: TextOverflow.ellipsis,
                    style: PostinoText.body.copyWith(color: c.inkMuted),
                  ),
                if (attachments.isNotEmpty)
                  // Only shown: they open from the Conversazione, and a drag that starts on one moves the card.
                  IgnorePointer(
                    child: Wrap(
                      spacing: PostinoSpacing.s2,
                      runSpacing: PostinoSpacing.s2,
                      children: [for (final a in attachments) PostinoAttachmentChip(name: a.name, size: a.size)],
                    ),
                  ),
              ],
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(PostinoSpacing.s4, 0, PostinoSpacing.s4, PostinoSpacing.s4),
          child: Text(moreLabel, style: PostinoText.labelSm.copyWith(color: c.brand)),
        ),
      ],
    );
  }
}

/// The band of the Account on top of the card.
class const _Band({required final PostinoAccountRef account, required final String name, required final String time})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final c = context.pc;
    final swatch = c.account(account.color);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: PostinoSpacing.s4, vertical: PostinoSpacing.s2),
      decoration: BoxDecoration(
        color: swatch.subtle,
        border: Border(
          bottom: BorderSide(color: swatch.color, width: PostinoBorder.accountBarWidth),
        ),
      ),
      child: Row(
        spacing: PostinoSpacing.s2,
        children: [
          PostinoAccountMark(color: account.color, initial: account.initial, size: PostinoSize.iconMd),
          Expanded(
            child: Text(name, style: PostinoText.labelSm.copyWith(color: c.ink)),
          ),
          Text(time, style: PostinoText.meta.copyWith(color: c.ink)),
        ],
      ),
    );
  }
}

/// The stamp of the Azione, in the middle of the dragged card.
class const _Stamp({
  required final PostinoSwipeAction action,
  required final Color background,
  required final Color foreground,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(horizontal: PostinoSpacing.s4),
    child: Material(
      color: background,
      elevation: PostinoElevation.e3,
      borderRadius: const BorderRadius.all(Radius.circular(PostinoRadius.full)),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: PostinoSpacing.s4, vertical: PostinoSpacing.s2),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          spacing: PostinoSpacing.s2,
          children: [
            PostinoIcon(action.icon, color: foreground),
            Flexible(
              child: Text(action.label, style: PostinoText.label.copyWith(color: foreground)),
            ),
          ],
        ),
      ),
    ),
  );
}
