// La coda offline delle Etichette, per l'Etichettatura automatica (#109): l'Etichetta si accoda solo se il messaggio
// non ha un'Etichetta dell'utente e l'Etichetta è ancora automatica con la stessa attivazione, controllato nella
// stessa transazione della scrittura.

import 'package:flutter_test/flutter_test.dart';
import 'package:postino/core/data/postino_database.dart';
import 'package:postino/core/domain/mail_action.dart';
import 'package:postino/core/domain/mail_provider.dart';
import 'package:postino/core/domain/message.dart';

import '../../support/fake_mail_provider.dart';

const _viaggi = Label(id: 'Label_12', name: 'Viaggi', kind: LabelKind.etichetta);
const _lavoro = Label(id: 'Label_7', name: 'Lavoro', kind: LabelKind.etichetta);

/// The activation of Viaggi the classification used.
const _at = 1000;

void main() {
  late PostinoDatabase db;
  setUp(() async {
    db = PostinoDatabase.inMemory();
    await db.postinoSettingsDao.write(
      'auto_labels/a1',
      '{"${_viaggi.id}": {"automatic": true, "activatedAt": $_at}}',
      at: DateTime.utc(2026),
    );
    await db.messagesDao.applySync(
      'a1',
      SyncBatch(
        cursor: '1',
        labels: const [_viaggi, _lavoro],
        messages: [
          msg('plain', labelIds: const [inboxLabelId, 'UNREAD', 'CATEGORY_UPDATES']),
          msg('mine', labelIds: [inboxLabelId, _lavoro.id]),
          msg('junk', labelIds: const [spamLabelId]),
          msg('deleted', labelIds: const [trashLabelId]),
        ],
      ),
    );
  });
  tearDown(() => db.close());

  test('system labels are not Etichette dell\'utente: the Etichetta is put on and queued', () async {
    expect(await db.intentsDao.queueAutoLabel('a1', 'plain', _viaggi.id, activatedAt: _at), isTrue);
    final intent = (await db.intentsDao.pending('a1', now: 0)).single;
    expect((intent.messageId, intent.attribute, intent.wanted), ('plain', 'label:${_viaggi.id}', 'true'));
  });

  test("a message with an Etichetta dell'utente, or gone, is skipped: nothing written", () async {
    expect(await db.intentsDao.queueAutoLabel('a1', 'mine', _viaggi.id, activatedAt: _at), isFalse);
    expect(await db.intentsDao.queueAutoLabel('a1', 'gone', _viaggi.id, activatedAt: _at), isFalse);
    expect(await db.intentsDao.pending('a1', now: 0), isEmpty);
    final rows = await (db.select(db.messageLabels)..where((t) => t.labelId.equals(_viaggi.id))).get();
    expect(rows, isEmpty);
  });

  test('a message in Spam or in the Cestino is skipped: where the Provider moves it, that would take it out', () async {
    for (final id in ['junk', 'deleted']) {
      expect(await db.intentsDao.queueAutoLabel('a1', id, _viaggi.id, activatedAt: _at), isFalse, reason: id);
    }
    expect(await db.intentsDao.pending('a1', now: 0), isEmpty);
  });

  test('an Etichetta switched off, or off and on again, since the classification: nothing written', () async {
    for (final json in [
      '{"${_viaggi.id}": {"automatic": false}}',
      '{"${_viaggi.id}": {"automatic": true, "activatedAt": 2000}}',
    ]) {
      await db.postinoSettingsDao.write('auto_labels/a1', json, at: DateTime.utc(2026));
      expect(await db.intentsDao.queueAutoLabel('a1', 'plain', _viaggi.id, activatedAt: _at), isFalse, reason: json);
    }
    expect(await db.intentsDao.pending('a1', now: 0), isEmpty);
  });

  group('a write that may have arrived', () {
    Future<bool> attempted() async => (await db.intentsDao.voce('a1', 'plain', placementAttribute))!.attempted;

    test(
      'stays on the voce through the Azioni that merge into it and their Annulla, until the Provider answers',
      () async {
        await db.intentsDao.queue('a1', ['plain'], const Delete());
        expect(await attempted(), isFalse);
        await db.intentsDao.attempting('a1', 'plain');
        expect(await attempted(), isTrue);

        await db.intentsDao.queue('a1', ['plain'], const Archive(), heldUntil: 10);
        expect(await attempted(), isTrue);
        await db.intentsDao.cancelHeld('a1', ['plain'], const Archive(), now: 5);
        expect(await attempted(), isTrue);
        await db.intentsDao.queue('a1', ['plain'], const DeletePermanently());
        expect(await attempted(), isTrue);

        await db.intentsDao.done('a1', 'plain', placementAttribute, 'trash');
        expect(await attempted(), isFalse, reason: 'the Provider has it in the Cestino');
      },
    );
  });

  group('done() for a value the user changed while it was on its way', () {
    setUp(() => db.intentsDao.queue('a1', ['plain'], const Archive()));

    test('closes the Conflitto it was queued over: the Provider has what the user chose', () async {
      await db.intentsDao.conflict('a1', 'plain', placementAttribute, 'archive', 'snoozed');
      await db.intentsDao.queue('a1', ['plain'], const Delete());
      await db.intentsDao.queue('a1', ['plain'], const Restore());
      await db.intentsDao.done('a1', 'plain', placementAttribute, 'trash');
      expect(await db.conflictsDao.watch().first, isEmpty);
      final voce = (await db.intentsDao.pending('a1', now: 0)).single;
      expect((voce.wanted, voce.expected), ('inbox', 'trash'));
    });

    test('a refusal of the new one then shows what the Provider just took, not what a sync said before', () async {
      await db.messagesDao.applySync(
        'a1',
        SyncBatch(
          cursor: '2',
          messages: [
            msg('plain', labelIds: const [snoozedLabelId]),
          ],
        ),
      );
      expect((await db.intentsDao.pending('a1', now: 0)).single.synced, 'snoozed');
      await db.intentsDao.queue('a1', ['plain'], const Delete());
      await db.intentsDao.done('a1', 'plain', placementAttribute, 'archive');
      await db.intentsDao.rejected('a1', 'plain', placementAttribute, 'trash');
      expect(await db.attributesDao.read('a1', 'plain', placementAttribute), 'archive');
    });
  });
}
