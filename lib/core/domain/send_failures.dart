import 'dart:async';

import 'package:injectable/injectable.dart';

import 'error_log.dart';
import 'notifications.dart';

/// A message of an Account whose send failed for good; `conversationId`: the Conversazione it answered (null: a new
/// message), where its Bozza goes back to after Invia.
typedef SendFailure = ({String accountId, String messageId, String? conversationId});

/// Where a send that failed for good after the Annulla invio window is told (#422): the app in front says it with a
/// Snackbar ([failed], Riprova), the app in the background with a notification. Both isolates that send report here;
/// only the app's sets [inForeground]; a background task first hands it to the app's isolate ([toApp]).
@lazySingleton
class SendFailures(final Notifications _notifications, final ErrorLog _log) {
  /// Nessun errore alla partenza, e l'app non è in primo piano finché non lo dice.
  this;

  /// Whether the app is in front: the app's isolate keeps it up to date, a background task never sets it.
  bool inForeground = false;

  /// Hands a failure and its subject to the app's isolate; true when the app, in front, took it. Set by a background
  /// task (Android's WorkManager may send while the app is open); by default nobody takes it.
  Future<bool> Function(SendFailure failure, String subject) toApp = _nobody;

  final _failed = StreamController<SendFailure>.broadcast();

  /// The failures reported while the app is in front.
  Stream<SendFailure> get failed => _failed.stream;

  /// [failure] happened: [subject] goes in the notification when the app is not in front.
  Future<void> report(SendFailure failure, {required String subject}) async {
    if (inForeground) return _failed.add(failure);
    // A notification the OS refuses must not break the send loop.
    try {
      if (await toApp(failure, subject)) return;
      await _notifications.sendFailed(failure, subject: subject);
    } on Object catch (e, s) {
      _log.record(e, stack: s, context: 'send failed ${failure.accountId}');
    }
  }
}

Future<bool> _nobody(SendFailure _, String _) async => false;
