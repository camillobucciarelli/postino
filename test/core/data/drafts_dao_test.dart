// The Bozze table (#35): local save, the synced mark, and the reconciliation with the Provider's Bozze folder.
import 'package:flutter_test/flutter_test.dart';
import 'package:postino/core/data/postino_database.dart';
import 'package:postino/core/domain/account.dart';
import 'package:postino/core/domain/mail_provider.dart';
import 'package:postino/core/domain/message.dart';

import '../../support/fake_mail_provider.dart';

OutgoingMessage _draft(String messageId, {String body = '<p>Ciao</p>'}) => OutgoingMessage(
  messageId: messageId,
  from: 'a@example.com',
  to: const ['b@example.com'],
  cc: const ['c@example.com'],
  bcc: const ['d@example.com'],
  subject: 's',
  body: body,
);

void main() {
  late PostinoDatabase db;
  setUp(() async {
    db = PostinoDatabase.inMemory();
    addTearDown(db.close);
    for (final id in ['a', 'b']) {
      await db.accountsDao.upsert(
        Account(id: id, address: '$id@example.com', provider: ProviderKind.gmail, color: 0, position: 0),
      );
    }
  });

  test('save and adopt for an Account removed meanwhile write nothing and say so', () async {
    await db.accountsDao.deleteByAccount('a');
    expect(await db.draftsDao.save('a', _draft('<x>'), updatedAt: 10), isFalse);
    expect(await db.draftsDao.adopt('a', _draft('<y>'), updatedAt: 11), isFalse);
    expect(await db.select(db.drafts).get(), isEmpty);
    expect(await db.draftsDao.save('b', _draft('<z>'), updatedAt: 12), isTrue);
  });

  test('save and adopt keep the reply headers, the Conversazione and the forwarded attachments (#37)', () async {
    const reply = OutgoingMessage(
      messageId: '<x>',
      from: 'a@example.com',
      to: ['b@example.com'],
      subject: 'Re: s',
      body: '<p>Ciao</p>',
      inReplyTo: '<o@example.com>',
      references: ['<p@example.com>', '<o@example.com>'],
      conversationId: 't-1',
      attachments: [
        ForwardedAttachment('m-9', Attachment(id: '1', name: 'a.pdf', size: 3, mimeType: 'application/pdf')),
        ForwardedAttachment('m-9', Attachment(id: '2', name: '', size: 0)),
      ],
    );
    await db.draftsDao.save('a', reply, updatedAt: 10);
    var r = (await db.draftsDao.byId('a', '<x>'))!;
    expect(
      (r.inReplyTo, r.references, r.conversationId),
      ('<o@example.com>', '<p@example.com>\n<o@example.com>', 't-1'),
    );
    expect(
      r.attachments!.map(
        (f) => (f.sourceMessageId, f.attachment.id, f.attachment.name, f.attachment.size, f.attachment.mimeType),
      ),
      [('m-9', '1', 'a.pdf', 3, 'application/pdf'), ('m-9', '2', '', 0, null)],
    );
    await db.draftsDao.adopt('a', _draft('<x>'), updatedAt: 11);
    r = (await db.draftsDao.byId('a', '<x>'))!;
    expect((r.inReplyTo, r.references, r.conversationId), (null, null, null));
    expect(r.attachments, isEmpty);
  });

  test('deviceAttachmentIds names the files from the device of every Bozza, of every Account (#416)', () async {
    expect(await db.draftsDao.deviceAttachmentIds(), isEmpty);
    Attachment file(String id) => Attachment(id: id, name: '$id.txt', size: 1);
    for (final (account, messageId, attachments) in [
      ('a', '<x>', [ForwardedAttachment(null, file('d1')), ForwardedAttachment('m-9', file('f1'))]),
      ('a', '<y>', [ForwardedAttachment(null, file('d2'))]),
      ('b', '<z>', [ForwardedAttachment(null, file('d3'))]),
      ('b', '<w>', const <ForwardedAttachment>[]),
    ]) {
      await db.draftsDao.save(
        account,
        OutgoingMessage(messageId: messageId, from: '', to: const [], subject: '', body: '', attachments: attachments),
        updatedAt: 10,
      );
    }
    expect(await db.draftsDao.deviceAttachmentIds(), {'d1', 'd2', 'd3'});
  });

  test('save keeps the content and marks the Bozza pending', () async {
    await db.draftsDao.save('a', _draft('<x>'), updatedAt: 10);
    final r = (await db.draftsDao.byId('a', '<x>'))!;
    expect(
      (r.recipients, r.cc, r.bcc, r.subject, r.body, r.updatedAt),
      ('b@example.com', 'c@example.com', 'd@example.com', 's', '<p>Ciao</p>', 10),
    );
    expect((r.pending, r.synced, r.remoteKnown), (true, false, false));
    expect(await db.draftsDao.pending('a'), hasLength(1));
  });

  test('synced clears pending only if the Bozza was not edited meanwhile', () async {
    await db.draftsDao.save('a', _draft('<x>'), updatedAt: 10);
    await db.draftsDao.save('a', _draft('<x>', body: '<p>2</p>'), updatedAt: 20);
    await db.draftsDao.synced('a', '<x>', 10, 'f');
    // Edited while the creation was in flight: still pending, but already on the Provider (no second POST).
    final mid = (await db.draftsDao.byId('a', '<x>'))!;
    expect((mid.pending, mid.synced), (true, true));
    await db.draftsDao.synced('a', '<x>', 20, 'f');
    final r = (await db.draftsDao.byId('a', '<x>'))!;
    expect((r.pending, r.synced), (false, true));
    // A later edit keeps the synced mark: the next replay is an update, not a creation.
    await db.draftsDao.save('a', _draft('<x>', body: '<p>3</p>'), updatedAt: 30);
    final again = (await db.draftsDao.byId('a', '<x>'))!;
    expect((again.pending, again.synced), (true, true));
  });

  test('two edits in the same millisecond get distinct versions, so an ack never covers the newer one', () async {
    await db.draftsDao.save('a', _draft('<x>'), updatedAt: 10);
    final first = (await db.draftsDao.byId('a', '<x>'))!.updatedAt;
    await db.draftsDao.save('a', _draft('<x>', body: '<p>2</p>'), updatedAt: 10);
    expect((await db.draftsDao.byId('a', '<x>'))!.updatedAt, greaterThan(first));
    await db.draftsDao.synced('a', '<x>', first, 'f');
    expect((await db.draftsDao.byId('a', '<x>'))!.pending, isTrue);
  });

  test('watch lists the Account Bozze newest first; remove drops one', () async {
    await db.draftsDao.save('a', _draft('<x>'), updatedAt: 10);
    await db.draftsDao.save('a', _draft('<y>'), updatedAt: 20);
    await db.draftsDao.save('b', _draft('<z>'), updatedAt: 30);
    expect((await db.draftsDao.watch('a').first).map((r) => r.messageId), ['<y>', '<x>']);
    await db.draftsDao.remove('a', '<y>');
    expect((await db.draftsDao.watch('a').first).map((r) => r.messageId), ['<x>']);
  });

  group('reconcile', () {
    Future<void> sync(List<Message> messages) =>
        db.messagesDao.applySync('a', SyncBatch(cursor: '1', messages: messages), fullSnapshot: true);

    test('marks a Bozza remoteKnown once the Provider lists it as DRAFT', () async {
      await db.draftsDao.save('a', _draft('<x@example.com>'), updatedAt: 10);
      await sync([
        msg('x', labelIds: const ['DRAFT']),
      ]);
      await db.draftsDao.reconcile('a');
      expect((await db.draftsDao.byId('a', '<x@example.com>'))!.remoteKnown, isTrue);
    });

    test('drops a synced, unedited Bozza gone from the Bozze folder', () async {
      await db.draftsDao.save('a', _draft('<x@example.com>'), updatedAt: 10);
      await db.draftsDao.synced('a', '<x@example.com>', 10, 'f');
      await sync([
        msg('x', labelIds: const ['DRAFT']),
      ]);
      await db.draftsDao.reconcile('a');
      await sync([]);
      await db.draftsDao.reconcile('a');
      expect(await db.draftsDao.byId('a', '<x@example.com>'), isNull);
    });

    test('keeps a Bozza whose message a full snapshot left behind (#252), until its retry', () async {
      await db.draftsDao.save('a', _draft('<x@example.com>'), updatedAt: 10);
      await db.draftsDao.synced('a', '<x@example.com>', 10, 'f');
      await sync([
        msg('x', labelIds: const ['DRAFT']),
      ]);
      await db.draftsDao.reconcile('a');
      await db.messagesDao.applySync('a', const SyncBatch(cursor: '2', deferredMessageIds: ['x']), fullSnapshot: true);
      await db.draftsDao.reconcile('a');
      expect(await db.draftsDao.byId('a', '<x@example.com>'), isNotNull);
    });

    test('keeps a Bozza edited locally, and one never acknowledged by the Provider', () async {
      await db.draftsDao.save('a', _draft('<x@example.com>'), updatedAt: 10);
      await db.draftsDao.save('a', _draft('<y@example.com>'), updatedAt: 10);
      await sync([
        msg('x', labelIds: const ['DRAFT']),
      ]);
      await db.draftsDao.reconcile('a');
      await sync([]);
      await db.draftsDao.reconcile('a');
      expect(await db.draftsDao.byId('a', '<x@example.com>'), isNotNull);
      expect(await db.draftsDao.byId('a', '<y@example.com>'), isNotNull);
    });
  });
}
