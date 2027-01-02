// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../atoms/postino_button.dart';
import '../atoms/postino_page_bound.dart';
import '../tokens/postino_text.dart';
import '../tokens/postino_theme.dart';

/// A Dialog asking the user to confirm a risky step: [title] says what is going on (a title, not selectable),
/// [message] and [note] explain it (selectable, so a domain can be copied). Esc and [cancelLabel] answer false,
/// [confirmLabel] true; the focus starts on [cancelLabel], so Enter cancels and never confirms by accident.
/// The key that opened it, still held, answers nothing.
Future<bool> showPostinoConfirmDialog(
  BuildContext context, {
  required String title,
  required String message,
  required String confirmLabel,
  required String cancelLabel,
  String? note,
}) async {
  final page = PostinoPageBound.pageOf(context);
  return await showDialog<bool>(
        context: context,
        builder: (context) {
          final c = context.pc;
          return PostinoPageBound(
            page: page,
            child: Focus(
              canRequestFocus: false,
              includeSemantics: false,
              onKeyEvent: _ignoreHeld,
              child: AlertDialog(
                // Enlarged text on a phone: title and message scroll, the buttons stay.
                scrollable: true,
                title: Text(title),
                content: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    SelectableText(message, style: PostinoText.body.copyWith(color: c.ink)),
                    if (note != null) ...[
                      const SizedBox(height: 12),
                      SelectableText(note, style: PostinoText.bodyQuote.copyWith(color: c.inkMuted)),
                    ],
                  ],
                ),
                actions: [
                  PostinoButton(
                    label: cancelLabel,
                    variant: PostinoButtonVariant.ghost,
                    autofocus: true,
                    onPressed: () => Navigator.pop(context, false),
                  ),
                  PostinoButton(label: confirmLabel, onPressed: () => Navigator.pop(context, true)),
                ],
              ),
            ),
          );
        },
      ) ??
      false;
}

/// A key held since before the dialog repeats on the button that took the focus: it is no press of it.
KeyEventResult _ignoreHeld(FocusNode _, KeyEvent event) =>
    event is KeyRepeatEvent && _pressing.contains(event.logicalKey) ? KeyEventResult.handled : KeyEventResult.ignored;

final _pressing = {LogicalKeyboardKey.enter, LogicalKeyboardKey.numpadEnter, LogicalKeyboardKey.space};
