import '../../domain/account.dart';
import '../../domain/error_log.dart';
import '../../domain/mail_action.dart';
import '../../domain/mail_provider.dart';
import '../../domain/platform_services.dart';
import '../../domain/result.dart';
import '../../domain/trash_purge.dart';
import '../mail_store.dart';
import 'account_gate.dart';
import 'account_queue.dart';
import 'notification_cleanup.dart';
import 'provider_factory.dart';
import 'queue_replay.dart';

/// One Svuota Cestino of an Account (#378, ADR 0008), from the confirm to its end. In doubt a message stays.
///
/// What may go is what the Provider has in the Cestino at the confirm. Then the offline queue goes first, and the
/// messages are deleted a batch at a time, each in a turn of its own of the Account's queue: a sync runs between two
/// batches, never across one, so it never brings back what a batch deleted.
class TrashEmptying(
  final String _accountId,
  final MailStore _store,
  final AccountGate _gate,
  final AccountQueue _queue,
  final QueueReplay _replay,
  final NotificationCleanup _cleanup,
  final Clock _clock,
  final ErrorLog _log,
) {
  /// The Provider's Cestino at the confirm: nothing else is deleted.
  TrashedIds _snapshot = const {};

  /// The Cestino here at the confirm, Message-IDs by id.
  Map<String, String> _here = const {};

  /// The messages of the Cestino here whose Elimina was still to send at the confirm.
  Set<String> _unsent = const {};

  final _deleted = <String>{};

  /// What the user acted on since the confirm: theirs wins, also once it reached the Provider.
  final _acted = <String>{};

  /// The Message-IDs of [_acted], in any Etichetta: an Azione sent before the list was read gives the message an id the
  /// list has and nothing here knows (IMAP). An empty one stands for every message without.
  final _theirs = <String>{};

  /// The reads of [_theirs], one after the other.
  Future<void> _learnt = Future.value();

  /// The Elimine this emptying turned into Elimina definitivamente, without those the user asked that for since.
  final _converted = <String>{};

  /// The user moves or labels [messageIds] now (an Annulla too): they are not deleted any more, from this moment. [forGood]:
  /// with Elimina definitivamente, which the user confirmed on its own and stays queued whatever becomes of this.
  /// The change must wait for the answer: after it, a sync may replace the row that has the Message-ID.
  Future<void> acted(Set<String> messageIds, {required bool forGood}) {
    _acted.addAll(messageIds);
    if (forGood) _converted.removeAll(messageIds);
    _learnt = _learnt.then((_) async {
      for (final id in messageIds) {
        if (await _store.rfcMessageId(_accountId, id) case final messageId?) _theirs.add(messageId);
      }
    });
    // A read that failed stops the emptying ([_stillToGo]), not the Azione.
    return _learnt.then((_) {}, onError: (_) {});
  }

  /// True when everything confirmed is gone from the Cestino.
  Future<bool> run() async {
    try {
      return await _empty();
    } finally {
      // What was not sent must be confirmed again: no later sync deletes it for good on its own.
      if (!_gate.removed(_accountId)) await _store.trash.takeBack(_accountId, {..._converted});
    }
  }

  Future<bool> _empty() async {
    _here = await _store.trash.messages(_accountId);
    _unsent = await _store.trash.unsent(_accountId);
    // Not in the queue: a sync running may take minutes, and what comes to the Cestino meanwhile must stay.
    if (!await _asked((provider) async => _take(await provider.trash()))) return false;
    await _sendQueue();
    // Those go through the queue alone: what an Elimina of ours puts in the Cestino now is not for this deletion.
    final todo = _snapshot.keys.where((id) => !_unsent.contains(id)).toList();
    for (var from = 0; from < todo.length;) {
      final done = await _queue.run(
        _accountId,
        () => _asked((provider) async {
          final batch = todo.skip(from).take(provider.purgeBatch).toSet();
          from += batch.length;
          return _purge(provider, batch);
        }),
      );
      if (!done) return false;
    }
    return _queue.run(_accountId, _nothingLeft);
  }

  Failure? _take(Result<TrashedIds> trash) {
    if (trash case Err(:final failure)) return failure;
    _snapshot = (trash as Ok<TrashedIds>).value;
    return null;
  }

  /// The Azioni still to send go first. An Elimina not sent yet becomes an Elimina definitivamente, its Annulla over,
  /// and follows its rules: a message that may have been restored elsewhere since goes back to the Cestino and stays.
  Future<void> _sendQueue() async {
    final now = _clock.now();
    _converted.addAll(_unsent.difference(await _store.trash.askedForGood(_accountId)).difference(_acted));
    await _store.act(_accountId, {..._converted}, const DeletePermanently(), at: now);
    await _replay.ifActive(_accountId, actionsOnly: true);
  }

  Future<Failure?> _purge(MailProvider provider, Set<String> batch) async {
    final purge = await provider.purgeTrash(batch, confirm: _stillToGo);
    // Also of a batch that stopped halfway. Removed meanwhile (#174): nothing of the Account is written.
    if (purge.deleted.isNotEmpty && !_gate.removed(_accountId)) await _forget(purge.deleted);
    return purge.failure;
  }

  /// Of [ids], about to be deleted, those with nothing of the user's to send.
  Future<Set<String>> _stillToGo(Set<String> ids) async {
    if (await _gate.active(_accountId) == null) return const {};
    final waiting = await _store.trash.waiting(_accountId);
    for (Future<void>? read; read != _learnt;) {
      await (read = _learnt);
    }
    // By Message-ID too: the message may have another id here (IMAP).
    final theirs = {...waiting.messageIds, ..._theirs};
    bool free(String id) => !_acted.contains(id) && !waiting.ids.contains(id) && !theirs.contains(_snapshot[id]);

    return ids.where(free).toSet();
  }

  /// Takes [deleted] away from here, also under the id it had before an Elimina whose new one no sync brought (IMAP).
  Future<void> _forget(Set<String> deleted) async {
    _deleted.addAll(deleted);
    final messageIds = {for (final id in deleted) ?_snapshot[id]}..remove('');
    final older = {
      for (final MapEntry(key: id, value: messageId) in _here.entries)
        if (messageIds.contains(messageId) && !_snapshot.containsKey(id) && !_unsent.contains(id)) id,
    };
    final gone = {...deleted, ...older};
    final conversations = await _cleanup.conversationsOf(_accountId, gone);
    await _store.trash.forget(_accountId, deleted, older: older);
    await _cleanup.clean(_accountId, gone, conversationIds: conversations);
  }

  /// Asked of the Provider again: a page that shifted while it was read may have hidden a message, and an Elimina sent
  /// meanwhile may have put one of [_unsent] there under an id the snapshot does not have (IMAP).
  Future<bool> _nothingLeft() async {
    var there = const <String, String?>{};
    final read = await _asked((provider) async {
      switch (await provider.trash()) {
        case Ok(:final value):
          there = value;
          return null;
        case Err(:final failure):
          return failure;
      }
    });
    if (!read) return false;
    final unsent = {for (final id in _unsent) ?_here[id]};
    final left = there.entries.any(
      // A list may still show for a while what was just deleted.
      (m) => !_deleted.contains(m.key) && (_snapshot.containsKey(m.key) || unsent.contains(m.value)),
    );
    return !left && (await _store.trash.left(_accountId, _unsent)).isEmpty;
  }

  /// Runs [call] if the Account may go to the Provider now; false when it may not, or [call] failed. A rate limit
  /// pauses the Account and a refused sign-in leaves it Da ricollegare, as for a sync.
  Future<bool> _asked(Future<Failure?> Function(MailProvider provider) call) async {
    final account = await _gate.active(_accountId);
    if (account == null) return false;
    final failure = await call(providerFor(account));
    if (failure == null) return true;
    if (_gate.removed(_accountId)) return false;
    final context = 'svuota Cestino ${account.provider.name}';
    switch (failure) {
      case AuthFailure():
        _log.record(failure, context: '$context, da ricollegare');
        await _store.setStatus(_accountId, AccountStatus.daRicollegare);
      case RateLimitFailure(:final retryAfter):
        _gate.rateLimited(_accountId, retryAfter);
        _log.failure(context, failure);
      case _:
        _log.failure(context, failure);
    }
    return false;
  }
}
