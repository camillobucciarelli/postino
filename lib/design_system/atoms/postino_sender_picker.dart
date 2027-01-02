// ignore: deprecated_member_use
import 'package:flutter/material.dart';

import '../tokens/postino_icons.dart';
import '../tokens/postino_theme.dart';
import '../tokens/postino_tokens.dart';
import 'postino_account_mark.dart';
import 'postino_focus_ring.dart';
import 'postino_icon.dart';

/// One Account a message can leave from; `name` is what the row and the menu show and read out (its address, with
/// the Provider when two Accounts share it).
typedef PostinoSenderOption = ({String id, PostinoAccountRef mark, String name});

/// The «Da» row of the composer: the sender's mark and name, a menu with the Accounts on tap, the chosen one marked as
/// in a PostinoChoiceRow (a check, read as the selected one of the group); not [enabled], it only shows the sender,
/// without the arrow.
class const PostinoSenderPicker({
  super.key,

  /// Account da cui si può inviare.
  required final List<PostinoSenderOption> options,

  /// Id dell'opzione scelta.
  required final String selectedId,

  /// Chiamata con l'id dell'opzione scelta dal menu.
  required final ValueChanged<String> onSelected,

  /// Nome accessibile della riga (es. «Da»).
  required final String label,

  /// Se il menu si apre; altrimenti mostra solo il mittente, senza freccia.
  final bool enabled = true,
}) extends StatefulWidget {
  /// Crea la riga «Da».
  this;

  @override
  State<PostinoSenderPicker> createState() => _PostinoSenderPickerState();
}

class _PostinoSenderPickerState() extends State<PostinoSenderPicker> {
  final _row = FocusNode(debugLabel: 'Da');

  /// The chosen Account: on desktop it is focused when the menu opens, so the arrows and Esc are the menu's.
  final _chosen = FocusNode(debugLabel: 'Account');

  @override
  void dispose() {
    _row.dispose();
    _chosen.dispose();
    super.dispose();
  }

  /// On the phone the field being written keeps the focus: taking it would close the keyboard.
  bool get _takesFocus => switch (Theme.of(context).platform) {
    TargetPlatform.macOS || TargetPlatform.windows || TargetPlatform.linux => true,
    TargetPlatform.android || TargetPlatform.iOS || TargetPlatform.fuchsia => false,
  };

  void _toggle(MenuController menu) {
    if (menu.isOpen) return menu.close();
    menu.open();
    if (!_takesFocus) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (menu.isOpen) _chosen.requestFocus();
    });
  }

  /// Back from the menu, unless the focus is already elsewhere (a click outside it).
  void _closed() {
    if (_takesFocus && primaryFocus?.context?.findAncestorWidgetOfExactType<MenuItemButton>() != null) {
      _row.requestFocus();
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = context.pc;
    final PostinoSenderPicker(:options, :selectedId, :label, :enabled) = widget;
    final selected = options.firstWhere((o) => o.id == selectedId);
    return MenuAnchor(
      onClose: _closed,
      menuChildren: [
        for (final o in options)
          MergeSemantics(
            child: Semantics(
              button: true,
              inMutuallyExclusiveGroup: true,
              checked: o.id == selectedId,
              child: MenuItemButton(
                focusNode: o.id == selectedId ? _chosen : null,
                onPressed: () => widget.onSelected(o.id),
                leadingIcon: PostinoAccountMark(color: o.mark.color, initial: o.mark.initial),
                trailingIcon: o.id == selectedId ? PostinoIcon(PostinoIcons.check, color: c.brand) : null,
                child: Text(o.name),
              ),
            ),
          ),
      ],
      builder: (context, menu, _) => MergeSemantics(
        child: Semantics(
          button: true,
          enabled: enabled,
          label: '$label: ${selected.name}',
          child: InkWell(
            focusNode: _row,
            onTap: enabled ? () => _toggle(menu) : null,
            // A control, not content: its address is out of any selection and of the merged label.
            child: ExcludeSemantics(
              child: SelectionContainer.disabled(
                child: PostinoFocusRing(
                  inset: true,
                  child: Container(
                    constraints: const BoxConstraints(minHeight: PostinoSize.touchTargetAndroid),
                    decoration: BoxDecoration(
                      border: Border(bottom: BorderSide(color: c.composerFieldDivider)),
                    ),
                    child: Row(
                      spacing: PostinoSpacing.s3,
                      children: [
                        Text(label, style: PostinoText.label.copyWith(color: c.inkMuted)),
                        PostinoAccountMark(color: selected.mark.color, initial: selected.mark.initial),
                        Expanded(
                          child: Text(selected.name, style: PostinoText.body.copyWith(color: c.ink)),
                        ),
                        if (enabled) PostinoIcon(PostinoIcons.chevronDown, color: c.inkMuted),
                      ],
                    ),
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
