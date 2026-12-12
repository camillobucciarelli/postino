// The send limit is the Provider's of the Account (#183): the same message passes for one and is refused for another.
import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:get_it/get_it.dart';
import 'package:postino/core/data/mime.dart';
import 'package:postino/core/data/sync_engine.dart';
import 'package:postino/core/domain/account.dart';
import 'package:postino/core/domain/message.dart';
import 'package:postino/core/domain/result.dart';
import 'package:postino/core/domain/send_limit.dart';

import '../../support/harness.dart';

OutgoingMessage _message(int bytes) => OutgoingMessage(
  messageId: '<x@example.com>',
  from: 'a@example.com',
  to: const ['b@example.com'],
  subject: 's',
  body: '<p>${'x' * bytes}</p>',
);

Matcher _refusedAt(int limit) => isA<Err<DateTime>>().having(
  (e) => e.failure,
  'failure',
  isA<SizeLimitFailure>().having((f) => f.limitBytes, 'limitBytes', limit),
);

void main() {
  late SyncEngine engine;
  const fourMb = 4 * 1024 * 1024;

  setUp(() async {
    final h = await Harness.create();
    await h.addAccount('g');
    await h.addAccount('m', provider: ProviderKind.microsoft);
    await h.addAccount('i', provider: ProviderKind.imap);
    await h.addAccount('c', provider: ProviderKind.icloud);
    engine = GetIt.I<SyncEngine>();
    await engine.syncAll();
  });

  test('the limits come from one place: Gmail 35 MB, Microsoft 3 MB, IMAP 25 MB, iCloud 20 MB', () {
    expect(sendLimitBytes(ProviderKind.gmail), 35 * 1024 * 1024);
    expect(sendLimitBytes(ProviderKind.microsoft), 3 * 1024 * 1024);
    expect(sendLimitBytes(ProviderKind.imap), 25 * 1024 * 1024);
    expect(sendLimitBytes(ProviderKind.icloud), 20 * 1000 * 1000);
  });

  test('a 4 MB message passes for a Gmail Account and for an IMAP one, and is refused for a Microsoft one', () async {
    expect(await engine.send('g', _message(fourMb)), isA<Ok<DateTime>>());
    expect(await engine.send('i', _message(fourMb)), isA<Ok<DateTime>>());
    expect(await engine.send('m', _message(fourMb)), _refusedAt(microsoftSendLimitBytes));
  });

  test('a message well under the Microsoft limit passes; a message over the Gmail limit is still refused', () async {
    expect(await engine.send('m', _message(microsoftSendLimitBytes ~/ 3)), isA<Ok<DateTime>>());
    expect(await engine.send('g', _message(gmailSendLimitBytes + 1)), _refusedAt(gmailSendLimitBytes));
  });

  test('a message over the IMAP limit is refused before the server is contacted', () async {
    expect(await engine.send('i', _message(imapSendLimitBytes + 1)), _refusedAt(imapSendLimitBytes));
  });

  test('a message over the iCloud limit is refused before the server is contacted', () async {
    expect(await engine.send('c', _message(icloudSendLimitBytes + 1)), _refusedAt(icloudSendLimitBytes));
  });

  for (final kind in [ProviderKind.gmail, ProviderKind.microsoft, ProviderKind.imap, ProviderKind.icloud]) {
    test('the biggest file the estimate lets into a ${kind.name} Bozza renders under the limit (#416)', () {
      final limit = sendLimitBytes(kind)!;
      final body = '<p>Ciao, ecco il file: è quello di ieri.</p>' * 200;
      // The biggest size the estimate accepts.
      var (lo, hi) = (0, limit);
      while (lo < hi) {
        final mid = (lo + hi + 1) ~/ 2;
        (lo, hi) = estimatedMimeBytes(mid, body) <= limit ? (mid, hi) : (lo, mid - 1);
      }
      final m = OutgoingMessage(
        messageId: '<x@example.com>',
        from: 'Ada Lovelace <a@example.com>',
        to: const ['b@example.com'],
        subject: 'Il file che mi avevi chiesto',
        body: body,
        attachments: [
          ForwardedAttachment(
            null,
            Attachment(id: '0' * 32, name: 'archivio.zip', size: lo, mimeType: 'application/zip'),
          ),
        ],
      );
      final raw = renderMime(m, DateTime.utc(2026, 12, 12), [Uint8List(lo)]);
      expect(utf8.encode(raw).length, lessThanOrEqualTo(limit));
    });
  }
}
