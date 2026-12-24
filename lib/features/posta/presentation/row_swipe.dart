import 'dart:async';

import 'package:flutter/semantics.dart' show CustomSemanticsAction;
import 'package:flutter/widgets.dart';

import '../../../core/domain/mail_action.dart';
import '../../../core/domain/swipe_actions.dart';
import '../../../design_system/design_system.dart';
import 'act_on_conversation.dart';
import 'conversation_actions.dart';
import 'conversation_labels.dart';
import 'snooze_row.dart';
import 'swipe_view.dart';

/// Swiping a row of the list (#147): the Azione the Impostazioni bind to each direction, on the row's whole
/// Conversazione, through the flow of #146 (same «Annulla»). «Applica Etichetta» and «Posticipa» open their picker; closing it
/// without a choice leaves the row as it was. [builder] makes the row, with the same two Azioni as semantic actions
/// (VoiceOver «azioni»), since a swipe is pointer only.
class const RowSwipe({
  super.key,
  required final String accountId,
  required final String conversationId,
  required final bool labelsAreFolders,

  /// Whether every message of the Conversazione is read, and whether one has the Stella.
  required final bool read,
  required final bool starred,

  /// The row's focus: it gets it back when the picker closes.
  required final FocusNode focusNode,
  required final SwipeActions actions,

  /// The Azioni of the Conversazione open beside the list, when it is this row's (see `RowMenu.onOpenAct`).
  final void Function(MailAction action)? onOpenAct,

  /// The Etichetta of the list: the Azioni and the picker reach only the messages it shows.
  final String? view,

  /// The side the row is off the screen on after a swipe that takes it away, until it is gone or back in place (see
  /// `PostinoSwipeRow.away`).
  final PostinoSwipeSide? away,

  /// A swipe whose Azione takes the row out of the list (Archivia, Elimina, Ripristina), before the Azione: the row
  /// slides off the screen, so the list closes after it without fading.
  final void Function(PostinoSwipeSide side)? onSlideOut,
  required final Widget Function(Map<CustomSemanticsAction, VoidCallback> semanticActions) builder,
}) extends StatelessWidget {
  SwipeView _view(BuildContext context, SwipeAction choice) =>
      swipeView(context, choice, starred: starred, read: read, view: view);

  @override
  Widget build(BuildContext context) => Builder(
    // The picker anchors to the row, which stays where it is: this context is outside the swiping part.
    builder: (row) {
      void run(SwipeAction choice) {
        final MailAction? action = _view(row, choice).action;
        if (action != null) {
          return actOnRow(row, accountId, conversationId, action, onOpenAct: onOpenAct, view: view);
        }
        if (choice == SwipeAction.snooze) {
          return unawaited(
            snoozeRow(row, accountId, conversationId, returnFocus: focusNode, onOpenAct: onOpenAct, view: view),
          );
        }
        unawaited(
          openLabelPicker(
            row,
            accountId: accountId,
            conversationId: conversationId,
            labelsAreFolders: labelsAreFolders,
            returnFocus: focusNode,
            view: view,
          ),
        );
      }

      final left = _view(row, actions.left).shown;
      final right = _view(row, actions.right).shown;
      return PostinoSwipeRow(
        left: left,
        right: right,
        away: away,
        onSwipe: (side) {
          final choice = side == PostinoSwipeSide.left ? actions.left : actions.right;
          final action = _view(row, choice).action;
          final out = action != null && leavesList(action, view);
          if (out) onSlideOut?.call(side);
          run(choice);
          return out;
        },
        child: builder({
          CustomSemanticsAction(label: left.label): () => run(actions.left),
          CustomSemanticsAction(label: right.label): () => run(actions.right),
        }),
      );
    },
  );
}
