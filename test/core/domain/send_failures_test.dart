// Where a send that failed for good is told (#422): a Snackbar in the app in front, the app's isolate when a background
// task sent it, a notification otherwise; a notification the OS refuses lands in the error log.
import 'package:flutter_test/flutter_test.dart';
import 'package:postino/core/domain/send_failures.dart';

import '../../support/fake_notifications.dart';
import '../../support/fake_platform.dart';

const _failure = (accountId: 'a1', messageId: '<m1@x>', conversationId: 't');

void main() {
  late FakeNotifications notifications;
  late FakeErrorLog log;
  late SendFailures failures;
  late List<SendFailure> shown;

  setUp(() {
    notifications = FakeNotifications();
    log = FakeErrorLog();
    failures = SendFailures(notifications, log);
    shown = [];
    failures.failed.listen(shown.add);
  });

  test('the app in front shows it, without a notification', () async {
    failures.inForeground = true;
    await failures.report(_failure, subject: 'Saluti');
    await pumpEventQueue();

    expect(shown, [_failure]);
    expect(notifications.sendFailures, isEmpty);
  });

  test("a background task hands it to the app's isolate in front, without a notification", () async {
    final relayed = <(SendFailure, String)>[];
    failures.toApp = (f, subject) async {
      relayed.add((f, subject));
      return true;
    };
    await failures.report(_failure, subject: 'Saluti');

    expect(relayed, [(_failure, 'Saluti')]);
    expect(notifications.sendFailures, isEmpty);
  });

  test('nobody in front: a notification, with the subject', () async {
    failures.toApp = (_, _) async => false;
    await failures.report(_failure, subject: 'Saluti');

    expect(notifications.sendFailures, [(_failure, 'Saluti')]);
    expect(shown, isEmpty);
  });

  test('a notification the OS refuses goes in the error log, and does not break the send loop', () async {
    notifications.sendFailedError = StateError('refused');
    await failures.report(_failure, subject: 'Saluti');

    expect(log.entries.single.$1, isA<StateError>());
  });
}
