// The attachments of a Bozza as JSON (#37, #416): a file from the device round-trips without `sourceMessageId`, and a
// Bozza saved before #416 (every attachment with its `sourceMessageId`) reads as forwarded, as it did.
import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:postino/core/data/tables/drafts_table.dart';
import 'package:postino/core/domain/message.dart';

void main() {
  const converter = ForwardedAttachmentsConverter();

  test('forwarded and device attachments round-trip, the device one without sourceMessageId', () {
    const atts = [
      ForwardedAttachment('m-9', Attachment(id: '1', name: 'a.pdf', size: 3, mimeType: 'application/pdf')),
      ForwardedAttachment(null, Attachment(id: 'ab12', name: 'foto.jpg', size: 2048, mimeType: 'image/jpeg')),
    ];
    final json = converter.toSql(atts);
    expect((jsonDecode(json) as List).last, isNot(contains('sourceMessageId')));
    expect(converter.fromSql(json), atts);
  });

  test('a Bozza saved before #416 reads as forwarded', () {
    const old = '[{"sourceMessageId":"m-9","id":"1","name":"a.pdf","size":3,"mimeType":"application/pdf"}]';
    expect(converter.fromSql(old), const [
      ForwardedAttachment('m-9', Attachment(id: '1', name: 'a.pdf', size: 3, mimeType: 'application/pdf')),
    ]);
  });
}
