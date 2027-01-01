import 'package:flutter/widgets.dart';

import '../tokens/postino_theme.dart';
import '../tokens/postino_tokens.dart';

/// The sender: the initials of [name] on a muted `label-*` tint derived from [address] (ADR 0009); [badge] (an
/// AccountMark) bottom right. Always decorative: the sender is written next to it.
class const PostinoAvatar({
  super.key,

  /// Nome del mittente: da qui le iniziali.
  required final String name,

  /// Indirizzo della stessa persona, da cui deriva la tinta: maiuscole e spazi attorno non contano.
  required final String address,

  /// Diametro del cerchio.
  final double size = PostinoSize.avatarMd,

  /// Segno dell'Account in basso a destra, se presente.
  final Widget? badge,
}) extends StatelessWidget {
  /// Crea l'avatar del mittente.
  this;

  @override
  Widget build(BuildContext context) {
    final c = context.pc;
    final (bg, fg) = postinoTint(c, address.trim().toLowerCase());
    return ExcludeSemantics(
      child: SizedBox.square(
        dimension: size,
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            Container(
              alignment: Alignment.center,
              decoration: BoxDecoration(color: bg, shape: BoxShape.circle),
              child: SelectionContainer.disabled(
                child: Text(
                  _initials(name),
                  textScaler: TextScaler.noScaling,
                  style: PostinoText.label.copyWith(
                    color: fg,
                    fontSize: (size * .36).roundToDouble(),
                    fontWeight: FontWeight.w600,
                    height: 1,
                  ),
                ),
              ),
            ),
            if (badge case final b?)
              Positioned(
                right: -3,
                bottom: -3,
                child: Container(
                  padding: const EdgeInsets.all(PostinoBorder.accountBadgeRing),
                  decoration: BoxDecoration(color: c.avatarBadgeRing, borderRadius: BorderRadius.circular(size * .15)),
                  child: b,
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// The `label-*` tint of [seed]: the address for the Avatar, the name for the LabelChip.
(Color, Color) postinoTint(PostinoColors c, String seed) {
  final tints = [
    (c.labelStoneBg, c.labelStoneFg),
    (c.labelSandBg, c.labelSandFg),
    (c.labelSageBg, c.labelSageFg),
    (c.labelSeaBg, c.labelSeaFg),
    (c.labelLilacBg, c.labelLilacFg),
    (c.labelBlushBg, c.labelBlushFg),
  ];
  return tints[_hash(seed) % tints.length];
}

/// Same hash as the design system's preview, so a name or an address gets the same tint.
int _hash(String s) {
  var n = 0;
  for (final u in s.codeUnits) {
    n = (n * 31 + u) & 0xFFFFFFFF;
  }
  return n;
}

String _initials(String name) =>
    name.split(RegExp(r'\s+')).where((w) => w.isNotEmpty).take(2).map((w) => w.characters.first).join().toUpperCase();
