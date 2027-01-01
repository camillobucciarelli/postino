import 'dart:convert';

import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:postino/core/data/postino_database.dart';
import 'package:postino/core/data/search_index_backlog.dart';
import 'package:postino/core/domain/mail_action.dart';
import 'package:postino/core/domain/mail_provider.dart';
import 'package:postino/core/domain/message.dart';
import 'package:sqlite3/sqlite3.dart';

import '../../support/fake_mail_provider.dart';

/// The v2-v4 bodies table, before it said HTML or text.
const _v4Bodies =
    'CREATE TABLE bodies (account_id TEXT NOT NULL, message_id TEXT NOT NULL, '
    'body TEXT NOT NULL, PRIMARY KEY (account_id, message_id))';

/// The v5-v8 bodies table: HTML or text, no attachments yet.
const _v5Bodies =
    "CREATE TABLE bodies (account_id TEXT NOT NULL, message_id TEXT NOT NULL, body TEXT NOT NULL, "
    "kind TEXT NOT NULL DEFAULT 'testo', PRIMARY KEY (account_id, message_id))";

const _v4Messages =
    'CREATE TABLE messages (account_id TEXT NOT NULL, id TEXT NOT NULL, message_id TEXT NOT NULL, '
    'conversation_id TEXT NOT NULL, sender TEXT NOT NULL, recipients TEXT NOT NULL, '
    'subject TEXT NOT NULL, snippet TEXT NOT NULL, date INTEGER NOT NULL, '
    'is_read INTEGER NOT NULL, is_starred INTEGER NOT NULL, PRIMARY KEY (account_id, id))';

const _v3Accounts =
    'CREATE TABLE accounts (id TEXT NOT NULL PRIMARY KEY, address TEXT NOT NULL, '
    'provider TEXT NOT NULL, color INTEGER NOT NULL, position INTEGER NOT NULL, '
    'status TEXT NOT NULL)';

/// Exists since v1; the v10 migration empties it.
const _syncCursors = 'CREATE TABLE sync_cursors (account_id TEXT NOT NULL PRIMARY KEY, cursor TEXT NOT NULL)';

/// The v5-v17 read queue, one column per attribute.
const _v17Intents =
    'CREATE TABLE intents (account_id TEXT NOT NULL, message_id TEXT NOT NULL, is_read INTEGER NULL, '
    'PRIMARY KEY (account_id, message_id))';

/// The v14-v17 Etichette queue.
const _v17LabelIntents =
    'CREATE TABLE label_intents (account_id TEXT NOT NULL, message_id TEXT NOT NULL, label_id TEXT NOT NULL, '
    'added INTEGER NOT NULL, PRIMARY KEY (account_id, message_id, label_id))';

/// Takes the Bozze of a current database back to their v18 shape: no expected value, no Conflitto.
Database _backToV18(Database raw) => raw
  ..execute('ALTER TABLE drafts DROP COLUMN expected')
  ..execute('ALTER TABLE drafts DROP COLUMN conflict');

/// Takes the queue of a current database back to its v17 shape: two queues, no Conflitti.
void _backToV17(Database raw) => _backToV18(raw)
  ..execute('DROP TABLE conflicts')
  ..execute('DROP TABLE intents')
  ..execute(_v17Intents)
  ..execute(_v17LabelIntents);

void main() {
  test('v23 adds whether a message has attachments: from the stored bodies, else unknown (null)', () async {
    final raw = sqlite3.openInMemory();
    final first = PostinoDatabase(NativeDatabase.opened(raw, closeUnderlyingOnClose: false));
    await first.customSelect('SELECT 1').get();
    await first.close();
    raw
      ..execute('ALTER TABLE messages DROP COLUMN has_attachments')
      ..execute(
        "INSERT INTO messages (account_id, id, message_id, conversation_id, sender, recipients, subject, snippet, "
        "date, is_read, is_starred) VALUES ('a1', 'm1', '<m1>', 't1', 'ada@example.test', '', 'Oggetto', '', 0, 0, 0)",
      )
      ..execute(
        "INSERT INTO messages (account_id, id, message_id, conversation_id, sender, recipients, subject, snippet, "
        "date, is_read, is_starred) VALUES ('a1', 'm2', '<m2>', 't2', 'ada@example.test', '', 'Con file', '', 0, 0, 0)",
      )
      ..execute(
        "INSERT INTO bodies (account_id, message_id, body, kind, attachments) "
        "VALUES ('a1', 'm2', 'x', 'testo', '[{\"id\":\"1\",\"name\":\"a.pdf\",\"size\":3}]')",
      )
      ..execute('PRAGMA user_version = 22');
    final db = PostinoDatabase(NativeDatabase.opened(raw));
    addTearDown(db.close);

    final rows = {for (final r in await db.select(db.messages).get()) r.id: r.hasAttachments};
    expect(rows, {'m1': null, 'm2': true}, reason: 'null unless a stored body already knew');
    expect(raw.select('PRAGMA user_version').first.values.first, 26);
  });

  test('v22 builds the full-text index of the messages and bodies already stored', () async {
    final raw = sqlite3.openInMemory();
    final first = PostinoDatabase(NativeDatabase.opened(raw, closeUnderlyingOnClose: false));
    await first.customSelect('SELECT 1').get();
    await first.close();
    raw
      ..execute('DROP TRIGGER search_index_insert')
      ..execute('DROP TRIGGER search_index_update')
      ..execute('DROP TRIGGER search_index_delete')
      ..execute('DROP TABLE search_index')
      ..execute(
        "INSERT INTO messages (account_id, id, message_id, conversation_id, sender, sender_name, recipients, subject, "
        "snippet, date, is_read, is_starred) VALUES ('a1', 'm1', '<m1>', 't1', 'ada@example.test', 'Ada Lovelace', "
        "'bruno@example.test', 'Fattura di ottobre', 'anteprima', 0, 0, 0)",
      )
      ..execute(
        "INSERT INTO bodies (account_id, message_id, body, kind) VALUES ('a1', 'm1', '<p>Il <b>preventivo</b></p>', 'html')",
      )
      ..execute('PRAGMA user_version = 21');
    final db = PostinoDatabase(NativeDatabase.opened(raw));
    addTearDown(db.close);

    String? found(String match) =>
        raw.select(
              'SELECT m.id FROM search_index JOIN messages m ON m.rowid = search_index.rowid WHERE search_index MATCH ?',
              [match],
            ).firstOrNull?['id']
            as String?;
    await db.customSelect('SELECT 1').get();
    for (final word in ['fattura', 'lovelace', 'bruno', 'anteprima']) {
      expect(found(word), 'm1', reason: word);
    }
    // The bodies wait for the backlog, out of the migration (#221).
    expect(found('preventivo'), isNull);
    await indexSearchBacklog(db);
    expect(found('preventivo'), 'm1');
    expect(found('Pb'), isNull);
    expect(raw.select('PRAGMA user_version').first.values.first, 26);
  });

  test('a v22 of the #142 branch, with the Account voci but no full-text index, gets the index', () async {
    final raw = sqlite3.openInMemory();
    final first = PostinoDatabase(NativeDatabase.opened(raw, closeUnderlyingOnClose: false));
    await first.customSelect('SELECT 1').get();
    await first.close();
    raw
      ..execute('DROP TRIGGER search_index_insert')
      ..execute('DROP TRIGGER search_index_update')
      ..execute('DROP TRIGGER search_index_delete')
      ..execute('DROP TABLE search_index')
      ..execute(
        "INSERT INTO messages (account_id, id, message_id, conversation_id, sender, sender_name, recipients, subject, "
        "snippet, date, is_read, is_starred) VALUES ('a1', 'm1', '<m1>', 't1', 'ada@example.test', 'Ada', "
        "'bruno@example.test', 'Fattura', 'anteprima', 0, 0, 0)",
      )
      ..execute('PRAGMA user_version = 22');
    final db = PostinoDatabase(NativeDatabase.opened(raw));
    addTearDown(db.close);

    await db.customSelect('SELECT 1').get();
    expect(raw.select("SELECT rowid FROM search_index WHERE search_index MATCH 'fattura'"), hasLength(1));
    expect(raw.select('PRAGMA user_version').first.values.first, 26);
  });

  test(
    'v26 adds to the queue whether a write may have arrived: of the voci queued before nobody knows, so yes',
    () async {
      final raw = sqlite3.openInMemory();
      final first = PostinoDatabase(NativeDatabase.opened(raw, closeUnderlyingOnClose: false));
      await first.messagesDao.applySync('a1', SyncBatch(cursor: '1', messages: [msg('m2')]));
      await first.close();
      raw
        ..execute('ALTER TABLE intents DROP COLUMN attempted')
        ..execute(
          'INSERT INTO intents (account_id, message_id, attribute, wanted, expected) '
          "VALUES ('a1', 'm1', 'placement', 'trash', 'inbox')",
        )
        ..execute('PRAGMA user_version = 25');
      final db = PostinoDatabase(NativeDatabase.opened(raw));
      addTearDown(db.close);

      expect((await db.select(db.intents).getSingle()).attempted, isTrue);
      await db.intentsDao.queue('a1', ['m2'], const Delete());
      expect((await db.intentsDao.voce('a1', 'm2', placementAttribute))!.attempted, isFalse, reason: 'a new one');
      expect(raw.select('PRAGMA user_version').first.values.first, 26);
    },
  );

  test(
    'v25 adds the Conversazione a message was written from to the outbox, null for the rows queued before',
    () async {
      final raw = sqlite3.openInMemory();
      final first = PostinoDatabase(NativeDatabase.opened(raw, closeUnderlyingOnClose: false));
      await first.customSelect('SELECT 1').get();
      await first.close();
      raw
        ..execute('ALTER TABLE outbox DROP COLUMN origin')
        ..execute(
          "INSERT INTO outbox (account_id, message_id, raw, recipients, cc, bcc, subject, body, version, send_after) "
          "VALUES ('a1', 'm1', '', '', '', '', '', '', 1, 0)",
        )
        ..execute('PRAGMA user_version = 24');
      final db = PostinoDatabase(NativeDatabase.opened(raw));
      addTearDown(db.close);

      expect((await db.select(db.outbox).getSingle()).origin, isNull);
      expect(raw.select('PRAGMA user_version').first.values.first, 26);
    },
  );

  test('v21 adds the SMTP acceptance to the outbox, null for the rows queued before', () async {
    final raw = sqlite3.openInMemory();
    final first = PostinoDatabase(NativeDatabase.opened(raw, closeUnderlyingOnClose: false));
    await first.customSelect('SELECT 1').get();
    await first.close();
    raw
      ..execute('ALTER TABLE outbox DROP COLUMN smtp_sent_at')
      ..execute(
        "INSERT INTO outbox (account_id, message_id, raw, recipients, cc, bcc, subject, body, version, send_after) "
        "VALUES ('a1', 'm1', '', '', '', '', '', '', 1, 0)",
      )
      ..execute('PRAGMA user_version = 20');
    final db = PostinoDatabase(NativeDatabase.opened(raw));
    addTearDown(db.close);

    expect((await db.select(db.outbox).getSingle()).smtpSentAt, isNull);
    expect(raw.select('PRAGMA user_version').first.values.first, 26);
  });

  test('v20 adds the Message-ID to the queue of Azioni, null for the voci queued before', () async {
    final raw = sqlite3.openInMemory();
    final first = PostinoDatabase(NativeDatabase.opened(raw, closeUnderlyingOnClose: false));
    await first.customSelect('SELECT 1').get();
    await first.close();
    raw
      ..execute('ALTER TABLE intents DROP COLUMN rfc_message_id')
      ..execute("INSERT INTO intents (account_id, message_id, attribute, wanted) VALUES ('a1', 'm1', 'read', 'true')")
      ..execute('PRAGMA user_version = 19');
    final db = PostinoDatabase(NativeDatabase.opened(raw));
    addTearDown(db.close);

    final v = await db.select(db.intents).getSingle();
    expect((v.messageId, v.rfcMessageId), ('m1', null));
    expect(raw.select('PRAGMA user_version').first.values.first, 26);
  });

  test('a v20 of the #142 branch, with the Account voci but no Message-ID in the queue, gets the Message-ID', () async {
    final raw = sqlite3.openInMemory();
    final first = PostinoDatabase(NativeDatabase.opened(raw, closeUnderlyingOnClose: false));
    await first.customSelect('SELECT 1').get();
    await first.close();
    raw
      ..execute('ALTER TABLE intents DROP COLUMN rfc_message_id')
      ..execute('ALTER TABLE outbox DROP COLUMN smtp_sent_at')
      ..execute("INSERT INTO intents (account_id, message_id, attribute, wanted) VALUES ('a1', 'm1', 'read', 'true')")
      ..execute('PRAGMA user_version = 20');
    final db = PostinoDatabase(NativeDatabase.opened(raw));
    addTearDown(db.close);

    // A plain select(intents) passes without the column: read it by name, as IntentsDao does.
    expect(await db.intentsDao.rfcMessageId('a1', 'm1'), isNull);
    expect(raw.select('PRAGMA user_version').first.values.first, 26);
  });

  test('v19 adds the expected value and the Conflitto of the Bozze, null for those stored before', () async {
    final raw = sqlite3.openInMemory();
    final first = PostinoDatabase(NativeDatabase.opened(raw, closeUnderlyingOnClose: false));
    await first.customSelect('SELECT 1').get();
    await first.close();
    _backToV18(raw);
    raw
      ..execute(
        "INSERT INTO drafts (account_id, message_id, recipients, cc, bcc, subject, body, updated_at, pending, synced, "
        "remote_known) VALUES ('a1', '<x>', 'b@example.com', '', '', 's', '<p>Ciao</p>', 7, 1, 1, 1)",
      )
      ..execute('PRAGMA user_version = 18');
    final db = PostinoDatabase(NativeDatabase.opened(raw));
    addTearDown(db.close);

    final d = await db.select(db.drafts).getSingle();
    expect((d.messageId, d.pending, d.expected, d.conflict), ('<x>', true, null, null));
    expect(raw.select('PRAGMA user_version').first.values.first, 26);
  });

  test('v18 moves the read and Etichette queues into the queue of Azioni, expecting the opposite value', () async {
    final raw = sqlite3.openInMemory();
    final first = PostinoDatabase(NativeDatabase.opened(raw, closeUnderlyingOnClose: false));
    await first.customSelect('SELECT 1').get();
    await first.close();
    _backToV17(raw);
    raw
      ..execute("INSERT INTO intents VALUES ('a1', 'm1', 1)")
      ..execute("INSERT INTO intents VALUES ('a1', 'm2', 0)")
      ..execute("INSERT INTO intents VALUES ('a1', 'm3', NULL)")
      ..execute("INSERT INTO label_intents VALUES ('a1', 'm1', 'Label_12', 1)")
      ..execute("INSERT INTO label_intents VALUES ('a1', 'm2', 'Label_7', 0)")
      ..execute('PRAGMA user_version = 17');
    final db = PostinoDatabase(NativeDatabase.opened(raw));
    addTearDown(db.close);

    final rows = await db.intentsDao.pending('a1', now: 0);
    expect(
      {for (final r in rows) (r.messageId, r.attribute, r.wanted, r.expected, r.heldUntil)},
      {
        ('m1', 'read', 'true', 'false', null),
        ('m2', 'read', 'false', 'true', null),
        ('m1', 'label:Label_12', 'true', 'false', null),
        ('m2', 'label:Label_7', 'false', 'true', null),
      },
    );
    expect(await db.select(db.conflicts).get(), isEmpty);
    expect(raw.select("SELECT name FROM sqlite_master WHERE name IN ('label_intents', 'intents_v17')"), isEmpty);
    expect(raw.select('PRAGMA user_version').first.values.first, 26);
  });

  test('v3 drops the Gmail system labels cached as Etichette, keeping user ones', () async {
    final raw = sqlite3.openInMemory()
      ..execute(
        'CREATE TABLE labels (account_id TEXT NOT NULL, id TEXT NOT NULL, '
        'name TEXT NOT NULL, kind TEXT NOT NULL, PRIMARY KEY (account_id, id))',
      )
      ..execute(_v3Accounts)
      ..execute(_syncCursors)
      ..execute(_v4Bodies)
      ..execute(_v4Messages)
      ..execute('PRAGMA user_version = 2');
    for (final id in ['INBOX', 'STARRED', 'CATEGORY_PERSONAL', 'Label_12']) {
      raw.execute("INSERT INTO labels VALUES ('a1', '$id', '$id', 'etichetta')");
    }
    final db = PostinoDatabase(NativeDatabase.opened(raw));
    addTearDown(db.close);

    final ids = await db.select(db.labels).map((l) => l.id).get();
    expect(ids, ['Label_12']);
  });

  test('v4 stores the Account color as its place in the palette', () async {
    final raw = sqlite3.openInMemory()
      ..execute(_v3Accounts)
      ..execute(_syncCursors)
      ..execute(_v4Bodies)
      ..execute(_v4Messages)
      ..execute('PRAGMA user_version = 3');
    // sky, olive, and a color no version ever assigned (falls back to the position).
    for (final (id, argb, position) in [('a1', 0xFF00779E, 0), ('a2', 0xFF6B6F00, 1), ('a3', 0xFF123456, 10)]) {
      raw.execute("INSERT INTO accounts VALUES ('$id', '$id@example.com', 'gmail', $argb, $position, 'attivo')");
    }
    final db = PostinoDatabase(NativeDatabase.opened(raw));
    addTearDown(db.close);

    final colors = {for (final a in await db.select(db.accounts).get()) a.id: a.color};
    expect(colors, {'a1': 0, 'a2': 5, 'a3': 2});
  });

  test('v5 says which stored bodies are HTML and adds the offline queue', () async {
    final raw = sqlite3.openInMemory()
      ..execute(_v3Accounts)
      ..execute(_syncCursors)
      ..execute(_v4Bodies)
      ..execute(_v4Messages)
      ..execute('PRAGMA user_version = 4');
    for (final (id, body) in [
      ('h', '<div dir="ltr">Ciao<br>Ada</div>'),
      ('p', '<p>Ciao</p>'),
      ('t', 'Ciao Ada,\r\nscrivi a <bruno@example.com>'),
    ]) {
      raw.execute("INSERT INTO bodies VALUES ('a1', '$id', '$body')");
    }
    final db = PostinoDatabase(NativeDatabase.opened(raw));
    addTearDown(db.close);

    final kinds = {for (final b in await db.select(db.bodies).get()) b.messageId: b.kind};
    expect(kinds, {'h': BodyKind.html, 'p': BodyKind.html, 't': BodyKind.testo});
    expect(await db.select(db.intents).get(), isEmpty);
  });

  test('v6 adds the Mittenti fidati, keeping what was there', () async {
    final raw = sqlite3.openInMemory()
      ..execute(_v3Accounts)
      ..execute(_syncCursors)
      ..execute(_v5Bodies)
      ..execute(_v4Messages)
      ..execute('PRAGMA user_version = 5')
      ..execute("INSERT INTO accounts VALUES ('a1', 'a1@example.com', 'gmail', 0, 0, 'attivo')");
    final db = PostinoDatabase(NativeDatabase.opened(raw));
    addTearDown(db.close);

    await db.trustedSendersDao.add('ada@example.com');
    expect(await db.trustedSendersDao.watchAll().first, {'ada@example.com'});
    expect(await db.select(db.accounts).get(), hasLength(1));
  });

  test('v7 splits the stored sender into address and name, adds Cc, one recipient per line', () async {
    final raw = sqlite3.openInMemory()
      ..execute(_v3Accounts)
      ..execute(_syncCursors)
      ..execute(_v5Bodies)
      ..execute(_v4Messages)
      ..execute('PRAGMA user_version = 6');
    for (final (id, sender, recipients) in [
      ('m1', 'Ada Okafor <ada@example.com>', 'me@example.com,Bruno <b@x.it>'),
      ('m2', 'news@shop.example', 'me@example.com'),
      ('m3', '=?UTF-8?Q?Nicol=C3=B2?= <n@x.it>', ''),
    ]) {
      raw.execute(
        "INSERT INTO messages VALUES ('a1', '$id', '<$id>', 't', '$sender', "
        "'$recipients', 'Oggetto', 'Anteprima', 0, 0, 0)",
      );
    }
    final db = PostinoDatabase(NativeDatabase.opened(raw));
    addTearDown(db.close);

    final rows = {
      for (final m in await db.select(db.messages).get()) m.id: (m.sender, m.senderName, m.recipients, m.cc),
    };
    expect(rows, {
      'm1': ('ada@example.com', 'Ada Okafor', 'me@example.com\nBruno <b@x.it>', ''),
      'm2': ('news@shop.example', null, 'me@example.com', ''),
      'm3': ('n@x.it', 'Nicolò', '', ''),
    });
  });

  test('v9 adds the attachments to the bodies: unknown for those stored before', () async {
    final raw = sqlite3.openInMemory()
      ..execute(_v3Accounts)
      ..execute(_syncCursors)
      ..execute(_v4Bodies)
      ..execute(_v4Messages)
      ..execute('PRAGMA user_version = 4')
      ..execute("INSERT INTO bodies VALUES ('a1', 'm1', 'Ciao')");
    final db = PostinoDatabase(NativeDatabase.opened(raw));
    addTearDown(db.close);

    final body = await db.select(db.bodies).getSingle();
    expect(body.body, 'Ciao');
    expect(body.attachments, isNull);
  });

  test('v10 adds the Bozze and the Bcc of the messages', () async {
    final raw = sqlite3.openInMemory()
      ..execute(_v3Accounts)
      ..execute(_syncCursors)
      ..execute(_v5Bodies)
      ..execute(_v4Messages)
      ..execute(
        "INSERT INTO messages VALUES ('a1', 'm1', '<m1>', 't', 'a@x.it', "
        "'me@example.com', 'Oggetto', 'Anteprima', 0, 0, 0)",
      )
      ..execute("INSERT INTO accounts VALUES ('a1', 'a1@example.com', 'gmail', 0, 0, 'attivo')")
      // The columns v7 added: a v9 database has them.
      ..execute('ALTER TABLE messages ADD COLUMN sender_name TEXT')
      ..execute("ALTER TABLE messages ADD COLUMN cc TEXT NOT NULL DEFAULT ''")
      ..execute('PRAGMA user_version = 9');
    final db = PostinoDatabase(NativeDatabase.opened(raw));
    addTearDown(db.close);

    await db.draftsDao.save(
      'a1',
      const OutgoingMessage(
        messageId: '<x>',
        from: 'a1@example.com',
        to: ['b@example.com'],
        subject: 's',
        body: '<p>Ciao</p>',
      ),
      updatedAt: 1,
    );
    expect(await db.select(db.drafts).get(), hasLength(1));
    expect((await db.customSelect('SELECT bcc FROM messages').get()).map((r) => r.read<String>('bcc')), ['']);
  });

  test('v10 clears the sync cursors, so the next sync brings the Bcc of the Bozze', () async {
    final raw = sqlite3.openInMemory()
      ..execute(_v3Accounts)
      ..execute(_syncCursors)
      ..execute(_v5Bodies)
      ..execute(_v4Messages)
      ..execute("INSERT INTO sync_cursors VALUES ('a1', '123')")
      // The columns v7 added: a v9 database has them.
      ..execute('ALTER TABLE messages ADD COLUMN sender_name TEXT')
      ..execute("ALTER TABLE messages ADD COLUMN cc TEXT NOT NULL DEFAULT ''")
      ..execute('PRAGMA user_version = 9');
    final db = PostinoDatabase(NativeDatabase.opened(raw));
    addTearDown(db.close);

    expect(await db.select(db.syncCursors).get(), isEmpty);
  });

  test('v24 puts the Accounts already here in the synced voci, to upload but older than any copy elsewhere', () async {
    final raw = sqlite3.openInMemory();
    // A current database taken back to the v23 shape: two Accounts, one of them with its voce already synced.
    final first = PostinoDatabase(NativeDatabase.opened(raw, closeUnderlyingOnClose: false));
    await first.customSelect('SELECT 1').get();
    await first.close();
    raw
      ..execute("INSERT INTO accounts VALUES ('gmail:a@b.c', 'a@b.c', 'gmail', 3, 1, 'daRicollegare')")
      ..execute("INSERT INTO accounts VALUES ('gmail:z@b.c', 'z@b.c', 'gmail', 0, 0, 'attivo')")
      ..execute(
        'INSERT INTO postino_settings (key, value, updated_at, device_id, deleted, dirty) '
        "VALUES ('accounts/gmail:z@b.c', '{\"x\":1}', 9, 'd', 0, 0)",
      )
      ..execute('PRAGMA user_version = 23');
    final db = PostinoDatabase(NativeDatabase.opened(raw));
    addTearDown(db.close);

    final a = (await db.postinoSettingsDao.readRow('accounts/gmail:a@b.c'))!;
    expect(jsonDecode(a.value!), {'address': 'a@b.c', 'provider': 'gmail', 'color': 3, 'position': 1});
    expect((a.updatedAt, a.deviceId, a.dirty, a.deleted), (0, '', true, false));
    final z = (await db.postinoSettingsDao.readRow('accounts/gmail:z@b.c'))!;
    expect((z.value, z.updatedAt, z.dirty), ('{"x":1}', 9, false));
    expect(raw.select('PRAGMA user_version').first.values.first, 26);
  });

  test('v17 adds the embeddings of the messages, keeping what was there', () async {
    final raw = sqlite3.openInMemory();
    // A current database taken back to the v16 shape: the embeddings dropped, one sync cursor in it.
    final first = PostinoDatabase(NativeDatabase.opened(raw, closeUnderlyingOnClose: false));
    await first.customSelect('SELECT 1').get();
    await first.close();
    _backToV17(raw);
    raw
      ..execute('DROP TABLE message_embeddings')
      ..execute("INSERT INTO sync_cursors (account_id, cursor) VALUES ('a1', '7')")
      ..execute('PRAGMA user_version = 16');
    final db = PostinoDatabase(NativeDatabase.opened(raw));
    addTearDown(db.close);

    // The table is there again (the DAO's save also wants the message: #174).
    await db.customStatement(
      "INSERT INTO message_embeddings (account_id, message_id, model_id, vector) VALUES ('a1', 'm1', 'model', x'00')",
    );
    expect(await db.select(db.messageEmbeddings).get(), hasLength(1));
    expect((await db.select(db.syncCursors).getSingle()).cursor, '7');
    expect(raw.select('PRAGMA user_version').first.values.first, 26);
  });

  test('v16 keeps the Impostazioni di Postino to upload, but older than any copy elsewhere', () async {
    final raw = sqlite3.openInMemory();
    // A current database taken back to the v15 shape: the voci with only key and value.
    final first = PostinoDatabase(NativeDatabase.opened(raw, closeUnderlyingOnClose: false));
    await first.customSelect('SELECT 1').get();
    await first.close();
    _backToV17(raw);
    raw
      ..execute('DROP TABLE postino_settings')
      ..execute('CREATE TABLE postino_settings (key TEXT NOT NULL PRIMARY KEY, value TEXT NOT NULL)')
      ..execute("INSERT INTO postino_settings VALUES ('auto_labels/a1', '{}')")
      ..execute('PRAGMA user_version = 15');
    final db = PostinoDatabase(NativeDatabase.opened(raw));
    addTearDown(db.close);

    expect(await db.postinoSettingsDao.read('auto_labels/a1'), '{}');
    final row = await db.select(db.postinoSettings).getSingle();
    // updatedAt 0: a second device migrating later never overwrites what another device already synced.
    expect((row.dirty, row.deleted, row.updatedAt), (true, false, 0));
    expect(raw.select('PRAGMA user_version').first.values.first, 26);
  });

  test('v15 adds the Impostazioni di Postino, keeping what was there', () async {
    final raw = sqlite3.openInMemory();
    // A current database taken back to the v14 shape: the Impostazioni di Postino dropped, one sync cursor in it.
    final first = PostinoDatabase(NativeDatabase.opened(raw, closeUnderlyingOnClose: false));
    await first.customSelect('SELECT 1').get();
    await first.close();
    _backToV17(raw);
    raw
      ..execute('DROP TABLE postino_settings')
      ..execute("INSERT INTO sync_cursors (account_id, cursor) VALUES ('a1', '7')")
      ..execute('PRAGMA user_version = 14');
    final db = PostinoDatabase(NativeDatabase.opened(raw));
    addTearDown(db.close);

    await db.postinoSettingsDao.write('k', 'v', at: DateTime.utc(2026));
    expect(await db.postinoSettingsDao.read('k'), 'v');
    expect((await db.select(db.syncCursors).getSingle()).cursor, '7');
    expect(raw.select('PRAGMA user_version').first.values.first, 26);
  });

  test('v14 adds the Etichette queue, keeping what was there', () async {
    final raw = sqlite3.openInMemory();
    // A current database taken back to the v13 shape: the Etichette queue dropped, one sync cursor in it.
    final first = PostinoDatabase(NativeDatabase.opened(raw, closeUnderlyingOnClose: false));
    await first.customSelect('SELECT 1').get();
    await first.close();
    _backToV17(raw);
    raw
      ..execute('DROP TABLE postino_settings')
      ..execute('DROP TABLE label_intents')
      ..execute("INSERT INTO sync_cursors (account_id, cursor) VALUES ('a1', '7')")
      ..execute('PRAGMA user_version = 13');
    final db = PostinoDatabase(NativeDatabase.opened(raw));
    addTearDown(db.close);

    await db.messagesDao.applySync('a1', SyncBatch(cursor: '', messages: [msg('m1')]), saveCursor: false);
    await db.intentsDao.queue('a1', ['m1'], const ApplyLabel('Label_12'));
    final row = (await db.intentsDao.pending('a1', now: 0)).single;
    expect((row.messageId, row.attribute, row.wanted, row.expected), ('m1', 'label:Label_12', 'true', 'false'));
    expect((await db.select(db.syncCursors).getSingle()).cursor, '7');
    expect(raw.select('PRAGMA user_version').first.values.first, 26);
  });

  test('v13 adds the outbox, keeping what was there', () async {
    final raw = sqlite3.openInMemory();
    // A current database taken back to the v12 shape: the outbox dropped, one sync cursor in it.
    final first = PostinoDatabase(NativeDatabase.opened(raw, closeUnderlyingOnClose: false));
    await first.customSelect('SELECT 1').get();
    await first.close();
    _backToV17(raw);
    raw
      ..execute('DROP TABLE postino_settings')
      ..execute('DROP TABLE label_intents')
      ..execute('DROP TABLE outbox')
      ..execute("INSERT INTO sync_cursors (account_id, cursor) VALUES ('a1', '7')")
      // The outbox queues only for an Account here (ADR 0016).
      ..execute("INSERT INTO accounts VALUES ('a1', 'a1@example.com', 'gmail', 0, 0, 'attivo')")
      ..execute('PRAGMA user_version = 12');
    final db = PostinoDatabase(NativeDatabase.opened(raw));
    addTearDown(db.close);

    await db.outboxDao.enqueue(
      OutboxCompanion.insert(
        accountId: 'a1',
        messageId: '<x>',
        version: 1,
        raw: 'Message-ID: <x>',
        recipients: 'b@example.com',
        cc: '',
        bcc: '',
        subject: 's',
        body: '<p>Ciao</p>',
        conversationId: const Value('t'),
        sendAfter: 1,
      ),
    );
    final row = (await db.outboxDao.due('a1', 1)).single;
    expect((row.failed, row.claimedUntil, row.conversationId), (false, null, 't'));
    expect((await db.select(db.syncCursors).getSingle()).cursor, '7');
    expect(raw.select('PRAGMA user_version').first.values.first, 26);
  });

  test(
    'v12 adds Reply-To and References to the messages and the reply headers to the Bozze, keeping what was there',
    () async {
      final raw = sqlite3.openInMemory()
        ..execute(_v3Accounts)
        ..execute(_syncCursors)
        ..execute(_v5Bodies)
        ..execute(_v4Messages)
        ..execute(
          "INSERT INTO messages VALUES ('a1', 'm1', '<m1>', 't', 'a@x.it', "
          "'me@example.com', 'Oggetto', 'Anteprima', 0, 0, 0)",
        )
        ..execute("INSERT INTO accounts VALUES ('a1', 'a1@example.com', 'gmail', 0, 0, 'attivo')")
        // The v4 messages schema is the v6 one: from here v7, v10, v12 and v13 all run.
        ..execute('PRAGMA user_version = 6');
      final db = PostinoDatabase(NativeDatabase.opened(raw));
      addTearDown(db.close);

      final m = await db.select(db.messages).getSingle();
      expect((m.id, m.replyTo, m.references), ('m1', null, null));
      await db.draftsDao.save(
        'a1',
        const OutgoingMessage(
          messageId: '<x>',
          from: 'a1@example.com',
          to: ['b@example.com'],
          subject: 's',
          body: '<p>Ciao</p>',
          inReplyTo: '<m1>',
          references: ['<m1>'],
          conversationId: 't',
        ),
        updatedAt: 1,
      );
      final d = await db.select(db.drafts).getSingle();
      expect((d.inReplyTo, d.references, d.conversationId), ('<m1>', '<m1>', 't'));
      expect(raw.select('PRAGMA user_version').first.values.first, 26);
    },
  );

  test('v12 keeps a populated v10 Bozza, the reply headers and attachments empty', () async {
    final raw = sqlite3.openInMemory();
    // A current database taken back to the v10 shape: the columns of #37 dropped, one Bozza in it.
    final first = PostinoDatabase(NativeDatabase.opened(raw, closeUnderlyingOnClose: false));
    await first.customSelect('SELECT 1').get();
    await first.close();
    _backToV17(raw);
    for (final c in ['in_reply_to', '"references"', 'conversation_id', 'attachments']) {
      raw.execute('ALTER TABLE drafts DROP COLUMN $c');
    }
    raw
      ..execute('DROP TABLE postino_settings')
      ..execute('DROP TABLE label_intents')
      ..execute('DROP TABLE outbox')
      ..execute('ALTER TABLE messages DROP COLUMN reply_to')
      ..execute('ALTER TABLE messages DROP COLUMN "references"')
      ..execute("INSERT INTO drafts VALUES ('a1', '<x>', 'b@example.com', '', '', 's', '<p>Ciao</p>', 7, 1, 0, 0)")
      ..execute('PRAGMA user_version = 10');
    final db = PostinoDatabase(NativeDatabase.opened(raw));
    addTearDown(db.close);

    final d = await db.select(db.drafts).getSingle();
    expect((d.messageId, d.body, d.updatedAt, d.pending), ('<x>', '<p>Ciao</p>', 7, true));
    expect((d.inReplyTo, d.references, d.conversationId, d.attachments), (null, null, null, null));
    expect(raw.select('PRAGMA user_version').first.values.first, 26);
  });

  test('a new database keeps the cursors it saves', () async {
    final db = PostinoDatabase(NativeDatabase.memory());
    addTearDown(db.close);
    await db.into(db.syncCursors).insert(SyncCursorsCompanion.insert(accountId: 'a1', cursor: '1'));
    expect(await db.select(db.syncCursors).get(), hasLength(1));
  });
}
