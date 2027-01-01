// The opaque cursor of a Microsoft Account.
import 'package:flutter_test/flutter_test.dart';
import 'package:postino/core/data/microsoft/graph_cursor.dart';

void main() {
  test('it reads back what it wrote', () {
    const cursor = GraphCursor('https://graph.microsoft.com/v1.0/me/mailFolders/delta?\$deltatoken=F', {
      'f-inbox': (label: 'INBOX', link: 'https://graph.microsoft.com/v1.0/me/mailFolders/f-inbox/messages/delta'),
    });
    final back = GraphCursor.decode(cursor.encode())!;
    expect(back.folders, cursor.folders);
    expect(back.messages, cursor.messages);
    expect(back.relist, isFalse);
  });

  test(
    'one of the version before the Cestino (#318) goes on, its folders to be listed again; an older one does not',
    () {
      String of(int version) =>
          '{"version": $version, "folders": "F", "messages": {"i": {"label": "INBOX", "link": "L"}}}';
      final back = GraphCursor.decode(of(2))!;
      expect(back.folders, 'F');
      expect(back.messages, {'i': (label: 'INBOX', link: 'L')});
      expect(back.relist, isTrue);
      expect(GraphCursor.decode(back.encode())!.relist, isFalse);
      expect(GraphCursor.decode(of(1)), isNull);
    },
  );

  test('another Provider\'s cursor, or a corrupted one, is not one', () {
    for (final s in [
      '4242',
      '',
      '{"version": 2, "folders": 1}',
      '{"version": 2, "folders": "x", "messages": {"a": 1}}',
    ]) {
      expect(GraphCursor.decode(s), isNull, reason: s);
    }
  });
}
