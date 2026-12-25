// The identity of the Spazio di sincronizzazione (ADR 0026): service and cloud account.
import 'package:flutter_test/flutter_test.dart';
import 'package:postino/core/domain/sync_space.dart';

void main() {
  test('the id names service and address, in lowercase, and reads back', () {
    final space = SyncSpace.of(SyncService.drive, ' Ada@Gmail.com ');
    expect(space.id, 'drive:ada@gmail.com');
    expect(SyncSpace.parse(space.id), space);
  });

  test('two accounts of the same service are two spaces', () {
    expect(
      const SyncSpace(SyncService.drive, 'ada@gmail.com'),
      isNot(const SyncSpace(SyncService.drive, 'bob@gmail.com')),
    );
  });

  test('anything else is no space: a service of a newer Postino, an Account, a broken value', () {
    for (final id in [null, '', 'drive', 'drive:', ':ada@gmail.com', 'dropbox:ada@gmail.com', 'gmail:ada@gmail.com']) {
      expect(SyncSpace.parse(id), isNull, reason: '$id');
    }
  });
}
