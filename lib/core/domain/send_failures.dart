import 'dart:async';

import 'package:injectable/injectable.dart';

import 'notifications.dart';

/// A message of an Account whose send failed for good.
typedef SendFailure = ({String accountId, String messageId});

/// Where a send that failed for good after the Annulla invio window is told (#422): the app in front says it with a
/// Snackbar ([failed], Riprova), the app in the background with a notification. Both isolates that send report here;
/// only the app's sets [inForeground], so the background task always notifies.
@lazySingleton
class SendFailures(final Notifications _notifications) {
  /// Nessun errore alla partenza, e l'app non è in primo piano finché non lo dice.
  this;

  /// Whether the app is in front: the app's isolate keeps it up to date, a background task never sets it.
  bool inForeground = false;

  final _failed = StreamController<SendFailure>.broadcast();

  /// The failures reported while the app is in front.
  Stream<SendFailure> get failed => _failed.stream;

  /// [messageId] of [accountId] failed for good: [title] and [body] go in the notification when the app is not in front.
  Future<void> report(String accountId, String messageId, {required String title, required String body}) async {
    if (inForeground) return _failed.add((accountId: accountId, messageId: messageId));
    // A notification the OS refuses must not break the send loop.
    try {
      await _notifications.sendFailed(accountId: accountId, messageId: messageId, title: title, body: body);
    } on Object catch (_) {}
  }
}
