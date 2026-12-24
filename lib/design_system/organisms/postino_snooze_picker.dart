// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../atoms/postino_focus_ring.dart';
import '../atoms/postino_icon.dart';
import '../tokens/postino_icons.dart';
import '../tokens/postino_theme.dart';
import '../tokens/postino_tokens.dart';

/// One momento of a [PostinoSnoozePicker]: [label] («Domani»), its [time] («08:00»; null for «Scegli data…»), and
/// [onTap], which takes it at once.
class const PostinoSnoozeOption({
  /// Icona della scelta.
  required final PostinoIconData icon,

  /// Nome della scelta.
  required final String label,

  /// Chiamata al tocco o con Invio.
  required final VoidCallback onTap,

  /// Orario già formattato.
  final String? time,
}) {
  /// Crea la scelta.
  this;
}

/// The momenti a Conversazione can be posticipata to, the content of a showPostinoPopover: [title], then the
/// [options] two by two (one by one with the text above 150%). One tap takes a momento; closing it does nothing.
/// The focus starts on the first; Tab and the arrows move it, Enter and Space take the focused one.
class const PostinoSnoozePicker({
  super.key,

  /// Titolo del foglio.
  required final String title,

  /// Le scelte, nell'ordine mostrato.
  required final List<PostinoSnoozeOption> options,
}) extends StatelessWidget {
  /// Crea il selettore.
  this;

  @override
  Widget build(BuildContext context) {
    final columns = MediaQuery.textScalerOf(context).scale(1) > 1.5 ? 1 : 2;
    return SingleChildScrollView(
      padding: const EdgeInsets.all(PostinoSpacing.s4),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: PostinoSpacing.s3,
        children: [
          Semantics(
            header: true,
            child: SelectionContainer.disabled(
              child: Text(title, style: PostinoText.sheetTitle.copyWith(color: context.pc.ink)),
            ),
          ),
          Shortcuts(
            shortcuts: const {
              SingleActivator(LogicalKeyboardKey.arrowLeft): DirectionalFocusIntent(TraversalDirection.left),
              SingleActivator(LogicalKeyboardKey.arrowRight): DirectionalFocusIntent(TraversalDirection.right),
              SingleActivator(LogicalKeyboardKey.arrowUp): DirectionalFocusIntent(TraversalDirection.up),
              SingleActivator(LogicalKeyboardKey.arrowDown): DirectionalFocusIntent(TraversalDirection.down),
            },
            child: Column(
              spacing: PostinoSpacing.s2,
              children: [
                for (var i = 0; i < options.length; i += columns)
                  // The two of a row are as high as the higher.
                  IntrinsicHeight(
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      spacing: PostinoSpacing.s2,
                      children: [
                        for (var j = i; j < i + columns; j++)
                          Expanded(
                            child: j < options.length
                                ? _Option(options[j], autofocus: j == 0)
                                : const SizedBox.shrink(),
                          ),
                      ],
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class const _Option(final PostinoSnoozeOption option, {required final bool autofocus}) extends StatefulWidget {
  @override
  State<_Option> createState() => _OptionState();
}

class _OptionState() extends State<_Option> {
  static const _radius = BorderRadius.all(Radius.circular(PostinoRadius.md));
  static const _minHeight = 88.0;
  var _focused = false;

  @override
  Widget build(BuildContext context) {
    final c = context.pc;
    final o = widget.option;
    // Selected to the eye only where the keyboard is in use, as the ring.
    final selected = _focused && FocusManager.instance.highlightMode == FocusHighlightMode.traditional;
    return MergeSemantics(
      child: Semantics(
        button: true,
        child: Material(
          color: selected ? c.surfaceSelected : c.surface,
          shape: RoundedRectangleBorder(
            borderRadius: _radius,
            side: BorderSide(color: selected ? c.brand : c.borderSubtle),
          ),
          child: InkWell(
            borderRadius: _radius,
            autofocus: widget.autofocus,
            onFocusChange: (f) => setState(() => _focused = f),
            onTap: o.onTap,
            child: PostinoFocusRing(
              borderRadius: _radius,
              child: Container(
                constraints: const BoxConstraints(minHeight: _minHeight),
                padding: const EdgeInsets.all(PostinoSpacing.s3),
                child: SelectionContainer.disabled(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    spacing: PostinoSpacing.s1,
                    children: [
                      PostinoIcon(o.icon, color: c.brand),
                      Text(o.label, style: PostinoText.label.copyWith(color: c.ink)),
                      if (o.time case final time?)
                        Text(
                          time,
                          style: PostinoText.meta.copyWith(
                            color: c.inkMuted,
                            fontFeatures: const [FontFeature.tabularFigures()],
                          ),
                        ),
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
}
