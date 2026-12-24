import 'package:injectable/injectable.dart';

import '../../../core/domain/inbox_repository.dart';

/// The Conversazioni a Sessione di smistamento went past that are still da leggere (Stella, Etichetta, Salta): one left
/// halfway starts again after them. By latest message, so a new reply brings the Conversazione back. For the app's life,
/// and forgotten once a Sessione gets to the end.
@lazySingleton
class TriagePassed() {
  final _messages = <(String, String)>{};

  static (String, String) _of(InboxEntry e) => (e.account.id, e.message.id);

  /// Whether a Sessione already went past [e].
  bool contains(InboxEntry e) => _messages.contains(_of(e));

  /// A Sessione went past [e].
  void add(InboxEntry e) => _messages.add(_of(e));

  /// Annulla: [e] is to do again.
  void remove(InboxEntry e) => _messages.remove(_of(e));

  /// The Sessione got to the end: the next one starts from everything da leggere.
  void clear() => _messages.clear();
}
