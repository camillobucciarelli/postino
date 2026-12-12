// A send that failed in a background task goes to the app's isolate while that one is in front (#422).
import 'package:flutter_test/flutter_test.dart';
import 'package:postino/core/data/send_failure_relay.dart';
import 'package:postino/core/domain/send_failures.dart';

const _failure = (accountId: 'a1', messageId: '<m1@x>', conversationId: null);

void main() {
  test('the app in front: it gets the failure and its subject', () async {
    final got = <(SendFailure, String)>[];
    final port = listenForRelayedFailures((f, subject) => got.add((f, subject)));
    addTearDown(() => stopRelayedFailures(port));

    expect(await relayFailureToApp(_failure, 'Saluti'), isTrue);
    await pumpEventQueue();
    expect(got, [(_failure, 'Saluti')]);
  });

  test('the app gone to the background: nobody takes it, the background task notifies', () async {
    stopRelayedFailures(listenForRelayedFailures((_, _) => fail('stopped')));

    expect(await relayFailureToApp(_failure, 'Saluti', wait: const Duration(milliseconds: 50)), isFalse);
  });
}
