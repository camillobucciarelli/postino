// ignore: deprecated_member_use
import 'package:flutter/material.dart';

import '../atoms/postino_focus_ring.dart';
import '../atoms/postino_icon.dart';
import '../atoms/postino_spinner.dart';
import '../tokens/postino_icons.dart';
import '../tokens/postino_theme.dart';
import '../tokens/postino_tokens.dart';

/// A cloud service to pick: a neutral mark (never the service's logo or color), its [name] and [details], and at the
/// end `external` when it opens the browser ([opensHint]), `chevron-right` when it [opensHere], `check` when [selected], a spinner while it is [busy]. The
/// whole row is one control, one Tab stop, read in one go; without [onTap] it is off.
class const PostinoServiceRow({
  super.key,

  /// Nome del servizio.
  required final String name,

  /// Righe sotto il nome: dove sta il file, o l'account collegato.
  required final List<String> details,

  /// Iniziale nel marchio; null per l'icona `cloud-off` di chi non ha un servizio.
  required final String? initial,

  /// Chiamata al tocco; null se la riga è spenta.
  required final VoidCallback? onTap,

  /// Cosa dice lo screen reader di una riga che apre il browser, o un modulo.
  final String? opensHint,

  /// The row opens a form here, not the browser: `chevron-right` in place of `external`.
  final bool opensHere = false,

  /// One choice out of many: whether it is the current one; null for a row that is only a button.
  final bool? selected,

  /// The service is being connected: a tap does nothing, and the screen reader hears [details].
  final bool busy = false,

  /// The row's focus, for a list that places it.
  final FocusNode? focusNode,

  /// Whether the focus starts here.
  final bool autofocus = false,
}) extends StatelessWidget {
  /// Crea la riga.
  this;

  @override
  Widget build(BuildContext context) {
    final c = context.pc;
    final off = onTap == null && !busy;
    final active = selected ?? false;
    final muted = off ? c.inkDisabled : c.inkMuted;
    return MergeSemantics(
      child: Semantics(
        button: selected == null,
        enabled: !off && !busy,
        inMutuallyExclusiveGroup: selected == null ? null : true,
        checked: selected,
        liveRegion: busy,
        hint: off || busy || active ? null : opensHint,
        child: Material(
          color: active ? c.surfaceSelected : Colors.transparent,
          child: InkWell(
            focusNode: focusNode,
            autofocus: autofocus,
            // Still a stop while busy: the focus does not jump away from the row just pressed.
            onTap: busy ? () {} : onTap,
            child: PostinoFocusRing(
              inset: true,
              child: Container(
                constraints: const BoxConstraints(minHeight: PostinoSize.touchTargetAndroid),
                padding: const EdgeInsets.symmetric(horizontal: PostinoSpacing.s6, vertical: PostinoSpacing.s2),
                child: SelectionContainer.disabled(
                  child: Row(
                    spacing: PostinoSpacing.s3,
                    children: [
                      ExcludeSemantics(child: _mark(c, off ? c.inkDisabled : c.ink)),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(name, style: PostinoText.label.copyWith(color: off ? c.inkDisabled : c.ink)),
                            for (final d in details) Text(d, style: PostinoText.caption.copyWith(color: muted)),
                          ],
                        ),
                      ),
                      if (busy)
                        ExcludeSemantics(child: PostinoSpinner(label: name))
                      else if (active)
                        PostinoIcon(PostinoIcons.check, color: c.brand)
                      else if (opensHint != null)
                        PostinoIcon(opensHere ? PostinoIcons.chevronRight : PostinoIcons.external, color: muted),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  /// A fixed square: the initial keeps its size with dynamic type.
  Widget _mark(PostinoColors c, Color ink) => Container(
    width: PostinoSize.avatarMd,
    height: PostinoSize.avatarMd,
    alignment: Alignment.center,
    decoration: BoxDecoration(color: c.surfacePressed, borderRadius: BorderRadius.circular(PostinoRadius.md)),
    child: switch (initial) {
      final initial? => Text(
        initial,
        textScaler: TextScaler.noScaling,
        style: PostinoText.label.copyWith(color: ink, height: 1),
      ),
      null => PostinoIcon(PostinoIcons.cloudOff, color: ink),
    },
  );
}
