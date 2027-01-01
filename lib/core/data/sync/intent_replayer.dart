import 'package:flutter/foundation.dart';

import '../../domain/action_outcome.dart';
import '../../domain/draft_content.dart';
import '../../domain/draft_outcome.dart';
import '../../domain/error_log.dart';
import '../../domain/mail_action.dart';
import '../../domain/mail_provider.dart';
import '../../domain/outbox_repository.dart';
import '../../domain/platform_services.dart';
import '../../domain/result.dart';
import '../mail_store.dart';

/// Pause in the edits after which a Bozza goes to the Provider (#35).
const draftDebounce = Duration(seconds: 5);

/// Replays the offline queue of an Account (ADR 0008): the Azioni, then the Bozze not on the Provider yet.
/// What fails stays queued and the next poll retries it. Called only from inside the Account's serial queue
/// of the sync engine: it never runs beside a sync or a send of the same Account.
class IntentReplayer(
  final MailStore _store,
  final OutboxRepository _outbox,
  final Clock _clock,
  final ErrorLog _log, {

  /// The Provider rate-limited the Account: no sync nor send before the deadline.
  required final void Function(String accountId, DateTime until) _pause,

  /// Whether the network is up: a call made then may have reached the Provider even if its answer did not come.
  required final bool Function() _online,

  /// The Account is being removed (#174): nothing more goes to its Provider.
  required final bool Function(String accountId) _removed,
}) {
  /// `pause` tells the engine the Provider rate-limited the Account.
  this;

  /// The Azioni sent whose answer was lost, by Account and message: one already applied at the next try is ours, not
  /// another device's.
  // ponytail: in memory, so an app killed between the call and its answer forgets it; a column on the voce if it shows.
  final _unanswered = <(String, String, String)>{};

  /// A Bozza edited within [draftDebounce] waits for its timer, unless [flush] (leaving the composer, reconnection).
  Future<void> replay(String accountId, MailProvider provider, {bool flush = false}) async {
    // Rate limited: the Bozze wait for the deadline too.
    if (await replayActions(accountId, provider)) return;
    await replayDrafts(accountId, provider, flush: flush);
  }

  /// One conditional call per voce (ADR 0008): applied or message gone, it leaves the queue; a Conflitto is kept
  /// open and never retried. A passing failure (offline, quota, auth) stops at once: each call would wait out the
  /// transport's backoff, holding the Account's queue for minutes; the rest stays queued for the next replay.
  /// True when it paused the Account.
  Future<bool> replayActions(String accountId, MailProvider provider) async {
    for (final captured in await _store.pendingActions(accountId, _clock.now())) {
      // Read again just before sending: what the user did during the earlier calls (resolved the Conflitto, merged
      // another Azione) wins over the list taken at the start.
      // ponytail: a change during this very call still races it; a per-voce lock if that ever shows.
      if (_removed(accountId)) return false;
      final current = await _store.currentAction(accountId, captured);
      if (current == null) continue;
      final sent = (accountId, current.messageId, current.action.attribute);
      final ours = _unanswered.remove(sent);
      final (q, outcome) = current.action is DeletePermanently
          ? await _deletePermanently(accountId, provider, current)
          : (current, await _send(accountId, provider, current, current.action));
      switch (outcome) {
        // A Posticipa this device brought back (#443), brought back or moved elsewhere meanwhile: the Provider's wins.
        case Ok(value: ActionApplied(already: true)) when !ours && await _store.returnedElsewhere(accountId, q):
          continue;
        case Ok(value: ActionConflict(:final providerValue))
            when await _store.returnedElsewhere(accountId, q, providerValue: providerValue):
          continue;
        // Not in the Cestino any more (#378): nothing was deleted, and there is nothing to decide.
        case Ok(value: ActionConflict(:final providerValue)) when q.action is DeletePermanently:
          await _store.notDeleted(accountId, q, providerValue);
        // Gone from the Provider: the voce is dropped in silence.
        case Ok(value: ActionMessageGone()) || Err(failure: NotFoundFailure()):
          await _store.actionDone(accountId, q, gone: true);
        case Ok(value: ActionApplied()):
          await _store.actionDone(accountId, q);
        case Ok(value: ActionConflict(:final providerValue, :final movedTo)):
          debugPrint('[sync] $accountId: Conflitto on ${q.messageId} ${q.action.attribute}');
          await _store.actionConflict(accountId, q, providerValue, movedTo: movedTo);
        // ponytail: a refusal (an Etichetta deleted elsewhere) would be retried forever, and the message may never
        // come back in the history: the voce is dropped and the change undone here.
        case Err(failure: final f && RejectedFailure()):
          _log.failure('action replay $accountId', f);
          await _store.actionRejected(accountId, q);
        case Err(:final failure):
          if (ours || _online()) _unanswered.add(sent);
          debugPrint('[sync] $accountId: action replay failed, $failure');
          _log.failure('action replay $accountId', failure);
          // Rate limited: the Account waits for the deadline, as after a sync or a send.
          if (failure case RateLimitFailure(:final retryAfter?)) {
            _pause(accountId, retryAfter);
            return true;
          }
          return false;
      }
    }
    return false;
  }

  /// Applies [action] for the voce [q]; one that moves the message leaves its mark there just before the write.
  Future<Result<ActionOutcome>> _send(String accountId, MailProvider provider, QueuedAction q, MailAction action) =>
      provider.applyAction(
        q.messageId,
        action,
        expected: q.expected,
        beforeWrite: action.attribute == placementAttribute ? () => _store.moveAttempted(accountId, q) : null,
      );

  /// Elimina definitivamente (#378). Only what is in the Cestino is deleted; found elsewhere, the message may be where
  /// the Elimina in the same voce left from, when no write of the voce ever went: then it is still at the value the
  /// voce expects, and goes to the Cestino first. At any other value it was moved elsewhere, and nothing is done.
  /// Once a write may have arrived (or the voce expects nothing: forced), the value proves nothing: the message may have
  /// been restored since. The voce then becomes an ordinary Elimina before anything goes, so that no retry finds in the
  /// Cestino what this put there and deletes it: the message stays there, where the user can confirm again.
  /// The voce the outcome is about comes with it.
  Future<(QueuedAction, Result<ActionOutcome>)> _deletePermanently(
    String accountId,
    MailProvider provider,
    QueuedAction q,
  ) async {
    Future<Result<ActionOutcome>> purge(Object? expected) =>
        provider.applyAction(q.messageId, q.action, expected: expected);
    final outcome = await purge(q.expected);
    if (outcome case Ok(value: ActionConflict(:final providerValue))) {
      final first = (messageId: q.messageId, action: const Delete(), expected: q.expected);
      if (q.expected == null || await _store.mayHaveMoved(accountId, q)) {
        if (!await _store.onlyDelete(accountId, q, providerValue)) return (q, outcome);
        return (first, await _send(accountId, provider, first, first.action));
      }
      if (providerValue != q.expected) return (q, outcome);
      final moved = await _send(accountId, provider, first, first.action);
      if (moved is! Ok<ActionOutcome> || moved.value is! ActionApplied) return (q, moved);
      await _store.actionDone(accountId, first);
      return (q, await purge(first.action.wanted));
    }
    return (q, outcome);
  }

  /// The Bozze not on the Provider yet; one edited within [draftDebounce] waits for its timer, unless [flush].
  Future<void> replayDrafts(String accountId, MailProvider provider, {bool flush = false}) async {
    for (final (:draft, :isNew, :updatedAt, :expected) in await _outbox.pendingDrafts(accountId)) {
      if (!flush && _clock.now().millisecondsSinceEpoch - updatedAt < draftDebounce.inMilliseconds) {
        continue;
      }
      // Queued while an earlier upload was in flight: it goes with its own MIME.
      if (await _outbox.isQueued(accountId, draft.messageId)) continue;
      if (_removed(accountId)) return;
      final saved = await provider.saveDraft(draft, isNew: isNew, expected: expected);
      // Removed during the upload: its Bozza here is gone, which must not read as «delete it on the Provider».
      if (_removed(accountId)) return;
      switch (saved) {
        // Edited elsewhere too (#149): the Bozza waits for the user's choice, its content here kept.
        case Ok(value: DraftDiverged(:final provider)):
          // Queued meanwhile: the send carries the version here, nothing to choose.
          if (await _outbox.isQueued(accountId, draft.messageId)) continue;
          debugPrint('[sync] $accountId: Conflitto on draft ${draft.messageId}');
          await _outbox.draftConflict(accountId, draft.messageId, provider);
        case Ok():
          // The message was queued or sent while the upload ran: the late remote Bozza must not survive.
          if (await _outbox.isQueued(accountId, draft.messageId) ||
              await _outbox.localDraft(accountId, draft.messageId) == null) {
            if (await provider.deleteDraft(draft.messageId) case Err(:final failure) when failure is! NotFoundFailure) {
              debugPrint('[sync] $accountId: late draft delete failed, $failure');
            }
            // A later Annulla reopens the row: it must upload as new, not as an update of the deleted copy.
            await _outbox.forgetRemoteDraft(accountId, draft.messageId);
            continue;
          }
          await _outbox.draftSynced(
            accountId,
            draft.messageId,
            updatedAt,
            fingerprint: DraftContent.of(draft).fingerprint,
          );
          debugPrint('[sync] $accountId: draft synced ${draft.messageId}');
        // Sent or deleted elsewhere: the local edit is dropped in silence (ADR 0008).
        case Err(failure: NotFoundFailure()):
          // Queued meanwhile: keep the row as new so Annulla reopens its content.
          if (await _outbox.isQueued(accountId, draft.messageId)) {
            await _outbox.forgetRemoteDraft(accountId, draft.messageId);
          } else {
            await _outbox.removeDraft(accountId, draft.messageId);
          }
        case Err(:final failure):
          debugPrint('[sync] $accountId: draft replay failed, $failure');
          _log.failure('draft replay $accountId', failure);
      }
    }
  }
}
