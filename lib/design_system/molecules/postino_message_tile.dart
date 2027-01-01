// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart' show CustomSemanticsAction;

import '../atoms/postino_account_mark.dart';
import '../atoms/postino_avatar.dart';
import '../atoms/postino_button.dart';
import '../atoms/postino_focus_ring.dart';
import '../atoms/postino_icon.dart';
import '../atoms/postino_label_chip.dart';
import '../tokens/postino_icons.dart';
import '../tokens/postino_theme.dart';
import '../tokens/postino_tokens.dart';

/// A Conversazione in the list (Comfortable): its latest message, and the thread [count] from 2.
/// With [account] (Posta unificata) it carries the Account's bar and the badge on the avatar;
/// inside one Account the AppBar already says where you are. [selected]: open in the detail pane.
class const PostinoMessageTile({
  super.key,

  /// Mittente dell'ultimo messaggio.
  required final String sender,

  /// Indirizzo del mittente, da cui la tinta dell'Avatar; nullo se [sender] è già l'indirizzo.
  final String? address,

  /// Oggetto della Conversazione.
  required final String subject,

  /// Anteprima del testo.
  required final String preview,

  /// Already formatted (“09:42”, “Ieri”, “lun”, “12 mar”).
  required final String time,

  /// Se ci sono messaggi non letti.
  required final bool unread,

  /// Se la Conversazione ha la Stella.
  required final bool starred,

  /// The whole row read out as one node: state, sender, subject, Stella, Account, time.
  required final String semanticLabel,

  /// Account a cui appartiene, in Posta unificata.
  final PostinoAccountRef? account,

  /// Numero di messaggi della Conversazione.
  final int count = 1,

  /// Se è aperta nel pannello di dettaglio.
  final bool selected = false,

  /// Chiamata al tocco; senza, la riga non è un pulsante.
  final VoidCallback? onTap,

  /// The row's focus, owned by the list so it can move it with the keyboard.
  final FocusNode? focusNode,

  /// Names of the user's Etichette, as small chips under the preview (wrapping); without any the row keeps its
  /// height. Read only through [semanticLabel], which should name them.
  final List<String> labels = const [],

  /// Open Conflitto: the row shows the local version with the `alert` sign (icon, not only color); [semanticLabel] should say it.
  final bool conflict = false,

  /// Of a Conversazione posticipata (#443), under the preview with the `clock` sign: that it came back («Posticipata») or
  /// until when it waits; [semanticLabel] should say it.
  final String? snoozed,

  /// A button under the preview that copies the Codice di accesso of the message (#466): its text and what it does.
  /// Pointer only, as the row is one stop and one node: the caller gives the keyboard its shortcut and the screen
  /// reader its action in [customSemanticsActions].
  final ({String label, VoidCallback onCopy})? code,

  /// Azioni semantiche personalizzate della riga (VoiceOver «azioni»): le stesse dello scorrimento.
  final Map<CustomSemanticsAction, VoidCallback>? customSemanticsActions,
}) extends StatelessWidget {
  /// Crea la riga di una Conversazione.
  this;

  @override
  Widget build(BuildContext context) {
    final c = context.pc;
    final d = context.density;
    final scale = MediaQuery.textScalerOf(context).scale(1);
    // Above 150% sender and subject wrap without ellipsis (#53) and the time moves under the sender; below, one line.
    final large = scale > 1.5;
    final fg = unread ? c.listItemFgUnread : c.listItemFgRead;
    final timeText = Text(
      time,
      style: unread
          ? PostinoText.metaStrong.copyWith(color: c.brand)
          : PostinoText.metaRead.copyWith(color: c.listItemMeta),
    );
    final a = account;
    return Semantics(
      container: true,
      label: semanticLabel,
      button: onTap != null,
      selected: selected,
      onTap: onTap,
      customSemanticsActions: customSemanticsActions,
      excludeSemantics: true,
      child: _FadingBackground(
        color: selected ? c.listItemBgSelected : c.listItemBg,
        child: InkWell(
          focusNode: focusNode,
          onTap: onTap,
          child: PostinoFocusRing(
            inset: true,
            child: Container(
              constraints: BoxConstraints(minHeight: d.rowHeight),
              decoration: BoxDecoration(
                border: Border(bottom: BorderSide(color: c.listItemDivider)),
              ),
              child: Stack(
                children: [
                  if (a != null)
                    Positioned(
                      key: const ValueKey('account-bar'),
                      left: 0,
                      top: 0,
                      bottom: 0,
                      width: PostinoBorder.accountBarWidth,
                      child: ColoredBox(color: c.account(a.color).color),
                    ),
                  _FadingLook(
                    look: (unread, starred),
                    padding: EdgeInsets.symmetric(horizontal: PostinoSpacing.s4, vertical: d.padY),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      spacing: d.gap,
                      children: [
                        PostinoAvatar(
                          name: sender,
                          address: address ?? sender,
                          size: d.avatar,
                          badge: a == null
                              ? null
                              : PostinoAccountMark(color: a.color, initial: a.initial, size: PostinoSize.accountBadge),
                        ),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                spacing: PostinoSpacing.s2,
                                children: [
                                  if (unread)
                                    Container(
                                      key: const ValueKey('unread'),
                                      width: PostinoSpacing.s2,
                                      height: PostinoSpacing.s2,
                                      decoration: BoxDecoration(color: c.unread, shape: BoxShape.circle),
                                    ),
                                  Expanded(
                                    child: Text(
                                      sender,
                                      maxLines: large ? null : 1,
                                      overflow: large ? TextOverflow.visible : TextOverflow.ellipsis,
                                      style: (unread ? PostinoText.sender : PostinoText.senderRead).copyWith(color: fg),
                                    ),
                                  ),
                                  if (count > 1)
                                    Container(
                                      key: const ValueKey('count'),
                                      padding: const EdgeInsets.symmetric(horizontal: PostinoSpacing.s1),
                                      decoration: BoxDecoration(
                                        border: Border.all(color: c.borderSubtle),
                                        borderRadius: BorderRadius.circular(PostinoRadius.xs),
                                      ),
                                      child: Text(
                                        '$count',
                                        style: PostinoText.meta.copyWith(
                                          color: c.listItemMeta,
                                          fontFeatures: const [FontFeature.tabularFigures()],
                                        ),
                                      ),
                                    ),
                                  if (!large) timeText,
                                ],
                              ),
                              if (large) timeText,
                              Row(
                                spacing: PostinoSpacing.s1,
                                children: [
                                  Expanded(
                                    child: Text(
                                      subject,
                                      maxLines: large ? null : 1,
                                      overflow: large ? TextOverflow.visible : TextOverflow.ellipsis,
                                      style: (unread ? PostinoText.subject : PostinoText.subjectRead).copyWith(
                                        color: fg,
                                      ),
                                    ),
                                  ),
                                  if (conflict)
                                    PostinoIcon(
                                      PostinoIcons.alert,
                                      key: const ValueKey('conflict'),
                                      size: PostinoSize.iconSm,
                                      color: c.warning,
                                    ),
                                  if (starred)
                                    PostinoIcon(
                                      PostinoIcons.star,
                                      size: PostinoSize.iconSm,
                                      color: c.star,
                                      filled: true,
                                    ),
                                ],
                              ),
                              if (d.previewLines > 0)
                                Text(
                                  preview,
                                  // The preview is an excerpt: capped even when large.
                                  maxLines: large ? d.previewLines * 2 : d.previewLines,
                                  overflow: TextOverflow.ellipsis,
                                  style: PostinoText.preview.copyWith(color: c.listItemFgRead),
                                ),
                              if (snoozed case final s?)
                                Padding(
                                  key: const ValueKey('snoozed'),
                                  padding: const EdgeInsets.only(top: PostinoSpacing.s1),
                                  child: Row(
                                    spacing: PostinoSpacing.s1,
                                    children: [
                                      PostinoIcon(PostinoIcons.clock, size: PostinoSize.iconSm, color: c.brand),
                                      Expanded(
                                        child: Text(s, style: PostinoText.metaStrong.copyWith(color: c.brand)),
                                      ),
                                    ],
                                  ),
                                ),
                              // No space above: the button's tap target already leaves it.
                              if (code case final code?)
                                ExcludeFocus(
                                  child: PostinoButton(
                                    key: const ValueKey('copy-code'),
                                    label: code.label,
                                    icon: PostinoIcons.copy,
                                    onPressed: code.onCopy,
                                    variant: PostinoButtonVariant.secondary,
                                    size: PostinoButtonSize.sm,
                                  ),
                                ),
                              if (labels.isNotEmpty)
                                Padding(
                                  key: const ValueKey('labels'),
                                  padding: const EdgeInsets.only(top: PostinoSpacing.s1),
                                  child: Wrap(
                                    spacing: PostinoSpacing.s1,
                                    runSpacing: PostinoSpacing.s1,
                                    children: [for (final l in labels) PostinoLabelChip(name: l)],
                                  ),
                                ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// The row's background: the selection colours it gradually (#282). The ink stays on the transparent Material.
class const _FadingBackground({required final Color color, required final Widget child}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => AnimatedContainer(
    duration: PostinoMotion.of(context, PostinoMotion.state),
    curve: PostinoMotion.standard,
    color: color,
    child: Material(type: MaterialType.transparency, child: child),
  );
}

/// The row's content: letto/non letto and the Stella fade from one [look] to the other (#282). Nothing focusable
/// inside (the focus is the InkWell's, outside), so the two looks can live side by side while they fade.
class const _FadingLook({
  required final Object look,
  required final EdgeInsetsGeometry padding,
  required final Widget child,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => AnimatedSwitcher(
    duration: PostinoMotion.of(context, PostinoMotion.toggle),
    switchInCurve: PostinoMotion.standard,
    switchOutCurve: PostinoMotion.standard,
    // Top-aligned like the row's own Stack.
    layoutBuilder: (current, previous) => Stack(children: [...previous, ?current]),
    child: Padding(key: ValueKey(look), padding: padding, child: child),
  );
}
