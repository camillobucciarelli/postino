import 'package:flutter/widgets.dart';

import '../../../core/domain/mail_action.dart';
import '../../../core/domain/swipe_actions.dart';
import '../../../design_system/design_system.dart';
import '../../../i18n/strings.g.dart';
import 'conversation_actions.dart';

/// What a swipe does and shows; `action` is null for Applica Etichetta and Posticipa, which open their picker.
typedef SwipeView = ({MailAction? action, PostinoSwipeAction shown});

/// [choice] of the Impostazioni on a Conversazione of [view]: Stella and letto/non letto as toggles of [starred] and
/// [read].
SwipeView swipeView(
  BuildContext context,
  SwipeAction choice, {
  required bool starred,
  required bool read,
  required String? view,
}) {
  final t = context.t.azioni;
  // In the Cestino Archivia, Elimina and Posticipa are Ripristina (#372): it is the one Azione that takes the row away.
  // In Posticipati only Archivia is (#443): Elimina and Posticipa (another momento) have their sense there.
  final restores = switch (choice) {
    SwipeAction.archive => comesBack(view),
    SwipeAction.delete || SwipeAction.snooze => isTrash(view),
    _ => false,
  };
  if (restores) {
    return (
      action: const Restore(),
      shown: (label: t.restore, icon: PostinoIcons.inbox, tone: PostinoSwipeTone.archive),
    );
  }
  return switch (choice) {
    SwipeAction.archive => (
      action: const Archive(),
      shown: (label: t.archive, icon: PostinoIcons.archive, tone: PostinoSwipeTone.archive),
    ),
    SwipeAction.delete => (
      action: const Delete(),
      shown: (label: t.delete, icon: PostinoIcons.trash, tone: PostinoSwipeTone.delete),
    ),
    SwipeAction.star => (
      action: starred ? const Unstar() : const Star(),
      shown: (label: starred ? t.unstar : t.star, icon: PostinoIcons.star, tone: PostinoSwipeTone.star),
    ),
    SwipeAction.markRead => (
      action: read ? const MarkUnread() : const MarkRead(),
      shown: read
          ? (label: t.markUnread, icon: PostinoIcons.mail, tone: PostinoSwipeTone.read)
          : (label: t.markRead, icon: PostinoIcons.mailOpen, tone: PostinoSwipeTone.read),
    ),
    SwipeAction.applyLabel => (
      action: null,
      shown: (label: t.applyLabel, icon: PostinoIcons.tag, tone: PostinoSwipeTone.label),
    ),
    SwipeAction.snooze => (
      action: null,
      shown: (label: snoozeLabel(context, view), icon: PostinoIcons.clock, tone: PostinoSwipeTone.snooze),
    ),
  };
}
