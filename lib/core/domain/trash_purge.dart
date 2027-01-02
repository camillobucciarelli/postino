import 'package:equatable/equatable.dart';

import 'result.dart';

/// What is in the Cestino on the Provider (#378), by Provider id. The value is the Message-ID (RFC 5322) where an id
/// changes as its message moves (IMAP), so the same message is known under an older one; null elsewhere.
typedef TrashedIds = Map<String, String?>;

/// What a batch of Svuota Cestino did (#378, `MailProvider.purgeTrash`): a batch may stop halfway.
class const TrashPurge({
  /// The messages deleted for good. Any other of the batch was not in the Cestino any more, was kept, or comes after
  /// [failure].
  final Set<String> deleted = const {},

  /// Why it stopped; null when it went through.
  final Failure? failure,
}) extends Equatable {
  /// Crea l'esito; senza argomenti non è stato eliminato nulla.
  this;

  @override
  List<Object?> get props => [deleted, failure];
}
