import 'package:flutter/widgets.dart';

import '../../../core/domain/mail_action.dart';
import '../../../core/domain/message.dart' show snoozedLabelId, trashLabelId;
import '../../../design_system/design_system.dart';
import '../../../i18n/strings.g.dart';
import 'posta_shortcuts.dart';

/// One Azione on a Conversazione as the header and the row menu show it.
typedef ConversationAction = ({MailAction action, String label, PostinoIconData icon});

/// Whether [view] is the Cestino: Archivia gives way to Ripristina (#372), and Elimina to Elimina definitivamente
/// (#378).
bool isTrash(String? view) => view == trashLabelId;

/// Whether [view] is Posticipati (#443).
bool isSnoozed(String? view) => view == snoozedLabelId;

/// Whether what [view] shows is out of the posta in arrivo for now: Ripristina brings it back, in place of Archivia.
bool comesBack(String? view) => isTrash(view) || isSnoozed(view);

/// The name of Posticipa: in Posticipati it changes the momento.
String snoozeLabel(BuildContext context, String? view) =>
    isSnoozed(view) ? context.t.azioni.snoozeChange : context.t.azioni.snooze;

/// The Azioni of a Conversazione, in order (#146): Archivia (Ripristina where [view] [comesBack]), Elimina (Elimina
/// definitivamente in the Cestino, which asks first: `confirmDeletePermanently`), then Stella and letto/non letto as
/// toggles of [starred] (a message has the Stella) and [read] (every message is read). Posticipa asks when first: it
/// is not among them ([snoozeLabel]).
List<ConversationAction> conversationActions(
  BuildContext context, {
  required bool starred,
  required bool read,
  required String? view,
}) {
  final t = context.t.azioni;
  return [
    comesBack(view)
        ? (action: const Restore(), label: t.restore, icon: PostinoIcons.inbox)
        : (action: const Archive(), label: t.archive, icon: PostinoIcons.archive),
    isTrash(view)
        ? (action: const DeletePermanently(), label: t.deletePermanently, icon: PostinoIcons.trash)
        : (action: const Delete(), label: t.delete, icon: PostinoIcons.trash),
    starred
        ? (action: const Unstar(), label: t.unstar, icon: PostinoIcons.star)
        : (action: const Star(), label: t.star, icon: PostinoIcons.star),
    read
        ? (action: const MarkUnread(), label: t.markUnread, icon: PostinoIcons.mail)
        : (action: const MarkRead(), label: t.markRead, icon: PostinoIcons.mailOpen),
  ];
}

/// The Azione of a shortcut; [starred]: the Conversazione has the Stella, so `s` takes it off. `e` is
/// Ripristina where [view] [comesBack], and `#` Elimina definitivamente in the Cestino.
MailAction? mailActionFor(PostaAction action, {required bool starred, required String? view}) => switch (action) {
  PostaAction.archive => comesBack(view) ? const Restore() : const Archive(),
  PostaAction.delete => isTrash(view) ? const DeletePermanently() : const Delete(),
  PostaAction.star => starred ? const Unstar() : const Star(),
  PostaAction.markRead => const MarkRead(),
  PostaAction.markUnread => const MarkUnread(),
  _ => null,
};

/// Archivia, Elimina (also definitivamente), Ripristina and Posticipa take the Conversazione out of the list of
/// [view]: the selection moves on. In Posticipati, Posticipa only changes its momento.
bool leavesList(MailAction action, String? view) =>
    action is Archive ||
    action is Delete ||
    action is DeletePermanently ||
    action is Restore ||
    action is Snooze && !isSnoozed(view);
