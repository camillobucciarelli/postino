import '../mail_store.dart';
import 'notification_cleanup.dart';

/// The Conversazioni posticipate brought back here whose return is not on the Provider yet (#443), checked before it
/// goes there: the user may have chosen another momento on another device meanwhile.
class PendingReturns(
  final MailStore _store,
  final NotificationCleanup _cleanup, {

  /// Reads the Impostazioni of the other devices, and writes them the returns of this one.
  required final Future<void> Function() _share,
}) {
  /// Before a replay, in the Account's queue: takes back each return whose momento, once the Impostazioni are read, is
  /// not a return any more. Nothing to do, and the Impostazioni not asked, while no return is queued.
  /// Without [read] the momenti are those here: the Impostazioni were read just now.
  Future<void> check(String accountId, {bool read = true}) async {
    final snoozes = _store.snoozes;
    if ((await snoozes.pendingReturns(accountId)).isEmpty) return;
    if (read) await _share();
    final momenti = await snoozes.of(accountId);
    // Read again: the user may have moved one while the Impostazioni came.
    for (final id in await snoozes.pendingReturns(accountId)) {
      if (momenti[id]?.returnedAt != null) continue;
      await snoozes.takeBackReturn(accountId, id);
      await _cleanup.cleanConversation(accountId, id);
    }
  }
}
