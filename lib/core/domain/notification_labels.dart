import 'message.dart';

/// The Etichette whose new mail notifies (#413) until the user chooses: the inbox alone. An Impostazione del
/// dispositivo, per Account: it is not synced.
const notificationLabelsDefault = {inboxLabelId};

/// Whether a message with [labelIds] is one to notify, with the Etichette [chosen]: at least one of its own is. The
/// Cestino never notifies, and a message in Spam (which no other view shows) follows the Spam choice alone.
bool notifiesIn(Iterable<String> labelIds, Set<String> chosen) {
  if (labelIds.contains(trashLabelId)) return false;
  if (labelIds.contains(spamLabelId)) return chosen.contains(spamLabelId);
  return labelIds.any(chosen.contains);
}
