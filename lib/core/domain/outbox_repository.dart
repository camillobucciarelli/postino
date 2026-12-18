import 'draft_content.dart';
import 'inbox_repository.dart';
import 'message.dart';

/// An outbox row as the sender reads it (#36): `version` tags its preparation, `sendAfter` (ms since epoch, UTC)
/// is when Annulla invio ends, `submitted` once SMTP accepted it (#175), `attempted` once a send was tried,
/// `failed` when the Provider refused it for good; `origin` the Conversazione it was written from.
typedef OutboxItem = ({
  String messageId,
  int version,
  String raw,
  String? conversationId,
  String? origin,
  int sendAfter,
  bool attempted,
  bool failed,
  bool submitted,
});

/// The local copy of a Bozza: `pending` while it has edits not on the Provider yet.
typedef LocalDraft = ({OutgoingMessage draft, bool pending, int updatedAt});

/// A Bozza whose content is not on the Provider yet; `isNew` when it never was; `expected` the impronta of the
/// version the Provider had at the last upload or sync (#149), null to write regardless.
typedef PendingDraft = ({OutgoingMessage draft, bool isNew, int updatedAt, String? expected});

/// The offline queue of what leaves the device (ADR 0008): the Bozze (#35) and the outbox (#36).
/// Only the sync engine writes here; the UI reads through [InboxRepository].
abstract interface class OutboxRepository() {
  /// Interfaccia: nessuno stato da costruire.
  this;

  // --- Bozze (#35) ---
  /// Salva o aggiorna la copia locale della Bozza, in attesa di arrivare al Provider.
  /// False, and nothing kept, when its Account was removed meanwhile.
  Future<bool> saveDraft(String accountId, OutgoingMessage draft, {required int updatedAt});

  /// A Bozza as the Provider has it (another client's, or edited elsewhere), kept here as already synced.
  /// False, and nothing kept, when its Account was removed meanwhile.
  Future<bool> adoptDraft(String accountId, OutgoingMessage draft, {required int updatedAt});

  /// La copia locale della Bozza, se c'è.
  Future<LocalDraft?> localDraft(String accountId, String messageId);

  /// The Provider's DRAFT message with this Message-ID, as stored, with its body if downloaded.
  Future<ConversationMessage?> remoteDraft(String accountId, String messageId);

  /// Whether another message shares the Conversazione of this one.
  Future<bool> hasSiblings(String accountId, String messageId);

  /// Le Bozze dell'Account il cui contenuto non è ancora sul Provider.
  Future<List<PendingDraft>> pendingDrafts(String accountId);

  /// True while [messageId] waits in the outbox: a Bozza PUT then would only delay its send in the Account's queue.
  Future<bool> isQueued(String accountId, String messageId);

  /// The content of [updatedAt], whose impronta is [fingerprint], reached the Provider.
  Future<void> draftSynced(String accountId, String messageId, int updatedAt, {required String fingerprint});

  /// The Provider has [provider], changed elsewhere (#149): the Bozza waits for the user's choice, its content here kept.
  Future<void> draftConflict(String accountId, String messageId, DraftContent provider);

  /// The remote copy was deleted: the local Bozza is new again.
  Future<void> forgetRemoteDraft(String accountId, String messageId);

  /// Elimina la copia locale della Bozza.
  Future<void> removeDraft(String accountId, String messageId);

  /// Re-keys the local Bozza [from] as [to], as new; false when there is none.
  Future<bool> rekeyDraft(String accountId, String from, String to);

  // --- Outbox (#36) ---
  /// Queues [message] with its rendered MIME [raw]; it goes once [sendAfter] (ms since epoch, UTC) has passed.
  /// False, and nothing queued, when its Account was removed meanwhile.
  Future<bool> enqueueOutgoing(
    String accountId,
    OutgoingMessage message, {
    required int version,
    required String raw,
    required int sendAfter,
  });

  /// The row of [messageId], if queued (or still being prepared).
  Future<OutboxItem?> outgoing(String accountId, String messageId);

  /// The row has its MIME and deadline; false when it was cancelled (or replaced) while preparing.
  Future<bool> outgoingReady(
    String accountId,
    String messageId, {
    required int version,
    required String raw,
    required int sendAfter,
  });

  /// Drops the row of a preparation that failed.
  Future<void> dropOutgoing(String accountId, String messageId, int version);

  /// Annulla invio: true when the row was still there and no sender (another isolate) is sending it now.
  /// [onlyFailed]: only when the Provider refused it for good.
  Future<bool> cancelOutgoing(String accountId, String messageId, int nowMs, {bool onlyFailed = false});

  /// The outbox rows whose window ended by [nowMs].
  Future<List<OutboxItem>> dueOutgoing(String accountId, int nowMs);

  /// True while the Account has anything queued to send (a failed row waits for the user, not the platform).
  Future<bool> hasOutgoing(String accountId);

  /// Takes the row version read at [sendAfter] for this sender until [untilMs] (#36); false when another isolate
  /// holds it or it was cancelled and queued again meanwhile.
  Future<bool> claimOutgoing(
    String accountId,
    String messageId, {
    required int sendAfter,
    required int untilMs,
    required int nowMs,
  });

  /// SMTP accepted the message at [nowMs] (#175): a replay appends the copy in Inviati and does not submit again.
  Future<void> outgoingSubmitted(String accountId, String messageId, {required int nowMs});

  /// A send failed and may be retried: the row is free again, for the next replay of either isolate.
  Future<void> unclaimOutgoing(String accountId, String messageId);

  /// The Provider refused the message for good: it stays, shown as failed, and is not retried.
  /// With [version], only that preparation's row.
  Future<void> outgoingFailed(String accountId, String messageId, {int? version});

  /// The Provider has the message as [providerId]: the outbox row and the local Bozza go, and the message is
  /// stored at once under Inviati, so the folder shows it before the next sync upserts the same id.
  Future<void> outgoingSent(
    String accountId,
    String messageId, {
    required String providerId,
    required int date,
    required int sendAfter,
  });
}
