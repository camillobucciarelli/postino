import 'dart:isolate';
import 'dart:ui' show IsolateNameServer;

import '../domain/send_failures.dart';

/// Android's WorkManager may send the outbox in its own isolate while the app is open (#422): a send that fails
/// there goes to the app's isolate while it is in front, which shows its Snackbar; otherwise the task notifies.
/// The same handshake as the buttons' (`relayToApp` of notification_action_relay.dart).
const _portName = 'it.postino/send_failures';

/// The app's isolate, while in front: takes the failures [relayFailureToApp] hands over, until [stopRelayedFailures].
ReceivePort listenForRelayedFailures(void Function(SendFailure failure, String subject) onFailure) {
  final port = ReceivePort();
  IsolateNameServer.removePortNameMapping(_portName);
  IsolateNameServer.registerPortWithName(port.sendPort, _portName);
  port.listen((message) {
    // Plain values only: the background task runs in another engine, another isolate group.
    if (message case [
      final String accountId,
      final String messageId,
      final String? conversationId,
      final String subject,
      final SendPort ack,
    ]) {
      ack.send(true);
      onFailure((accountId: accountId, messageId: messageId, conversationId: conversationId), subject);
    }
  });
  return port;
}

/// The app's isolate going to the background: the failures are notified again.
void stopRelayedFailures(ReceivePort port) {
  if (IsolateNameServer.lookupPortByName(_portName) == port.sendPort) {
    IsolateNameServer.removePortNameMapping(_portName);
  }
  port.close();
}

/// The background task: hands [failure] to the app's isolate; false when none answers within [wait] (the app is not
/// in front, or its isolate is gone and left its name behind), and then the caller notifies.
Future<bool> relayFailureToApp(
  SendFailure failure,
  String subject, {
  Duration wait = const Duration(seconds: 2),
}) async {
  final app = IsolateNameServer.lookupPortByName(_portName);
  if (app == null) return false;
  final ack = ReceivePort();
  try {
    app.send([failure.accountId, failure.messageId, failure.conversationId, subject, ack.sendPort]);
    return await ack.first.timeout(wait, onTimeout: () => false) == true;
  } finally {
    ack.close();
  }
}
