import '../../domain/mail_provider.dart';
import 'account_gate.dart';
import 'account_queue.dart';
import 'intent_replayer.dart';
import 'outbox_sender.dart';
import 'pending_returns.dart';
import 'provider_factory.dart';

/// Sends an Account's offline queue (ADR 0008): the Azioni and Bozze through [IntentReplayer], the due outbox
/// entries through [OutboxSender]. Nothing goes while the Provider's pause holds nor once the removal started (#174).
class QueueReplay(
  final IntentReplayer _intents,
  final OutboxSender _outbox,
  final AccountGate _gate,
  final AccountQueue _queue,
  final PendingReturns _returns,
) {
  /// The intents and Bozze, then the due outbox entries.
  /// With [outboxOnly] only the outbox goes (the 10 s timer and the WorkManager isolate): Bozze uploads
  /// have no cross-isolate claim, so they stay with their own timers and the sync's replay.
  /// Called only from inside the Account's serial queue.
  Future<void> run(String accountId, MailProvider provider, {bool flush = false, bool outboxOnly = false}) async {
    // Its removal started (#174): nothing more goes to the Provider.
    if (_gate.removed(accountId)) return;
    // A send ahead of this one in the queue may have just paused the Account.
    if (_gate.paused(accountId)) return;
    if (!outboxOnly) {
      await _returns.check(accountId);
      await _intents.replay(accountId, provider, flush: flush);
    }
    // The replay may have just paused it (a rate-limited Etichetta): no send before the deadline.
    if (_gate.paused(accountId)) return;
    await _outbox.sendDue(accountId, provider);
  }

  /// [run] in the Account's turn, unless its queue may not go to the Provider now.
  /// With [actionsOnly] (`MailSync.replayActions`, #211) only the Azioni go: the Bozze have no cross-isolate claim and
  /// the outbox is the app's or WorkManager's.
  Future<void> ifActive(
    String accountId, {
    bool flush = false,
    bool outboxOnly = false,
    bool actionsOnly = false,
  }) async {
    if (await _gate.active(accountId) case final account?) {
      final provider = providerFor(account);
      await _queue.run(
        accountId,
        () => actionsOnly
            ? beforeSync(accountId, provider)
            : run(accountId, provider, flush: flush, outboxOnly: outboxOnly),
      );
    }
  }

  /// Before a sync, the Azioni: a value changed elsewhere since they were queued is a Conflitto, not overwritten.
  /// Without [readSettings] the returns are checked against the momenti here: the Impostazioni were read just now.
  Future<void> beforeSync(String accountId, MailProvider provider, {bool readSettings = true}) async {
    if (_gate.paused(accountId)) return;
    await _returns.check(accountId, read: readSettings);
    await _intents.replayActions(accountId, provider);
  }

  /// After a sync, the Bozze and the outbox.
  Future<void> afterSync(String accountId, MailProvider provider) async {
    await _intents.replayDrafts(accountId, provider);
    if (!_gate.paused(accountId)) await _outbox.sendDue(accountId, provider);
  }
}
