import 'package:drift/drift.dart';

import '../../domain/message.dart';
import '../postino_database.dart';
import '../tables/labels_table.dart';

part 'labels_dao.g.dart';

/// The Account's labels. The `*In` methods add to a [Batch] of the caller's transaction (ADR 0008).
@DriftAccessor(tables: [Labels])
class LabelsDao(super.attachedDatabase) extends DatabaseAccessor<PostinoDatabase> with _$LabelsDaoMixin {
  /// Drops every label of the Account: a full snapshot brings them all again.
  void deleteAllIn(Batch b, String accountId) => b.deleteWhere(labels, (t) => t.accountId.equals(accountId));

  void upsertAllIn(Batch b, String accountId, List<Label> all) => b.insertAll(labels, [
    for (final l in all) LabelsCompanion.insert(accountId: accountId, id: l.id, name: l.name, kind: l.kind),
  ], mode: InsertMode.insertOrReplace);

  /// Stores one Etichetta of the Account, replacing the one with the same id.
  Future<void> upsert(String accountId, Label l) =>
      into(labels)
          .insertOnConflictUpdate(LabelsCompanion.insert(accountId: accountId, id: l.id, name: l.name, kind: l.kind));

  /// The Account's labels, once.
  Future<List<LabelRow>> all(String accountId) => (select(labels)..where((t) => t.accountId.equals(accountId))).get();

  /// The Account's own Etichette, by name; not Posticipati (#443), which is a place: put on or taken off by hand it
  /// would leave a Conversazione hidden with no momento di ritorno.
  Stream<List<LabelRow>> watchLabels(String accountId) =>
      (select(labels)
            ..where(
              (t) =>
                  t.accountId.equals(accountId) &
                  t.kind.equalsValue(LabelKind.etichetta) &
                  t.name.lower().equals(snoozedLabelName.toLowerCase()).not(),
            )
            ..orderBy([(t) => OrderingTerm.asc(t.name)]))
          .watch();

  /// Every Account's Etichette of both kinds (the user's folders on IMAP and Microsoft), by name: the drawer's (#311).
  /// Never a system folder, even one a creation named after it stored, nor Posticipati (#443), which has its own voice.
  Stream<List<LabelRow>> watchAll() =>
      (select(labels)
            ..where(
              (t) =>
                  t.id.isNotIn(const [inboxLabelId, draftLabelId, sentLabelId, trashLabelId, spamLabelId]) &
                  t.name.lower().equals(snoozedLabelName.toLowerCase()).not(),
            )
            ..orderBy([(t) => OrderingTerm.asc(t.name)]))
          .watch();

  /// Removes the Account's labels (Rimozione di un Account, #174).
  Future<void> deleteByAccount(String accountId) => (delete(labels)..where((t) => t.accountId.equals(accountId))).go();
}
