// The queue stores an Azione as its attribute and the value it wants: read back, it is the same Azione.
import 'package:flutter_test/flutter_test.dart';
import 'package:postino/core/data/action_codec.dart';
import 'package:postino/core/domain/mail_action.dart';

void main() {
  for (final action in const <MailAction>[
    MarkRead(),
    MarkUnread(),
    Star(),
    Unstar(),
    Archive(),
    Delete(),
    DeletePermanently(),
    Restore(),
    Snooze(),
    ApplyLabel('Label_12'),
    RemoveLabel('Label_12'),
  ]) {
    test('${action.runtimeType} comes back from the queue as it went in', () {
      expect(actionOf(action.attribute, encodeValue(action.wanted)), action);
    });
  }

  test('every Placement is the value of one Azione', () {
    for (final p in Placement.values) {
      expect(actionOf(placementAttribute, encodeValue(p)).wanted, p);
    }
  });
}
