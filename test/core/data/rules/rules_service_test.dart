// The Regole of an Account (#444): the copy here, the permission asked at the first write, the edit in two steps.
import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:postino/core/data/mail_store.dart';
import 'package:postino/core/data/oauth/oauth_tokens.dart';
import 'package:postino/core/data/postino_database.dart';
import 'package:postino/core/domain/account.dart';
import 'package:postino/core/domain/accounts_repository.dart';
import 'package:postino/core/domain/mail_action.dart';
import 'package:postino/core/domain/mail_sync.dart';
import 'package:postino/core/domain/message.dart';
import 'package:postino/core/domain/result.dart';
import 'package:postino/core/domain/rules/mail_rule.dart';
import 'package:postino/core/domain/rules/rule_content.dart';
import 'package:postino/core/domain/rules/rule_saved.dart';
import 'package:postino/core/domain/rules/rule_trait.dart';
import 'package:postino/core/domain/rules/rules_backend.dart';
import 'package:postino/core/domain/rules/rules_repository.dart';
import 'package:postino/core/domain/sync_space.dart';
import 'package:postino/core/domain/sync_space_repository.dart';
import 'package:postino/main.dart';

import '../../../support/fake_mail_provider.dart';
import '../../../support/fake_rules_backend.dart';
import '../../../support/harness.dart';

const _drive = 'https://www.googleapis.com/auth/drive.appdata';
const _filters = 'https://www.googleapis.com/auth/gmail.settings.filters';
final _old = MailRule.of('f1', RuleContent(from: 'a@b.it', star: true));
const _web = MailRule(
  id: 'w1',
  conditions: [RuleTrait(RuleTraitKind.words, 'a OR b')],
  actions: [RuleTrait(RuleTraitKind.forward, 'z@z.it')],
  editable: false,
);
final _changed = RuleContent(from: 'a@b.it', archive: true);

void main() {
  late Harness h;
  late FakeRulesBackend backend;
  late FakeMailProvider mail;
  RulesRepository rules() => getIt<RulesRepository>();
  Future<List<MailRule>?> known() => rules().watch('a1').first;

  setUp(() async {
    h = await Harness.create();
    mail = await h.addAccount('a1');
    h.consent.address = 'a1@example.com';
    backend = FakeRulesBackend([_old, _web]);
    getIt.registerSingleton<RulesBackend>(backend, instanceName: 'a1');
  });

  /// The Account may write only once the consent gave the permission.
  Future<void> withoutPermission({List<String> scopes = const ['https://mail.google.com/']}) async {
    await OAuthTokens(access: 'a', refresh: 'r', expiresAt: DateTime.utc(2030), scopes: scopes).write(h.keychain, 'a1');
    backend.granted = () => h.consent.runs > 0;
  }

  test('the list read is the one known offline, those of the Provider only included', () async {
    expect(await known(), isNull);
    expect(await rules().refresh('a1'), isA<Ok<void>>());
    backend.listFailure = const OfflineFailure();
    expect(await rules().refresh('a1'), isA<Err<void>>());
    expect(await known(), [_old, _web]);
    expect(h.consent.runs, 0);
  });

  test('removing the Account deletes the copy, and a list still being read does not bring it back', () async {
    await rules().refresh('a1');
    final gate = Completer<void>();
    backend.listGate = gate.future;
    final reading = rules().refresh('a1');
    await getIt<MailStore>().removeAccount('a1', at: h.clock.now());
    expect(await known(), isNull);
    gate.complete();
    await reading;
    expect(await known(), isNull);
  });

  test('an edit creates the new one, then deletes the old one', () async {
    await rules().refresh('a1');
    final saved = await rules().save('a1', _changed, replacing: _old);
    expect((saved as Ok<RuleSaved>).value, const RuleSaved());
    expect(backend.log, ['create new1', 'delete f1']);
    expect(await known(), [MailRule.of('new1', _changed), _web]);
  });

  test('an edit whose old Regola cannot be deleted leaves both, and says it', () async {
    await rules().refresh('a1');
    backend.deleteFailure = const OfflineFailure();
    final saved = await rules().save('a1', _changed, replacing: _old);
    expect((saved as Ok<RuleSaved>).value.oldKept, isTrue);
    expect(await known(), [_old, MailRule.of('new1', _changed), _web]);
  });

  test('an edit whose new Regola is refused leaves the old one', () async {
    await rules().refresh('a1');
    backend.createFailure = const RejectedFailure('no');
    expect(await rules().save('a1', _changed, replacing: _old), isA<Err<RuleSaved>>());
    expect(backend.log, isEmpty);
    expect(await known(), [_old, _web]);
  });

  test('an edit whose answer got lost still deletes the old one', () async {
    await rules().refresh('a1');
    backend.loseCreateAnswer = true;
    expect(await rules().save('a1', _changed, replacing: _old), isA<Ok<RuleSaved>>());
    expect(backend.log, ['create new1', 'delete f1']);
    expect(await known(), [MailRule.of('new1', _changed), _web]);
  });

  test('a creation without an answer nor a list to check says that it is not known', () async {
    await rules().refresh('a1');
    backend
      ..loseCreateAnswer = true
      ..listFailure = const OfflineFailure();
    final saved = await rules().save('a1', _changed, replacing: _old);
    expect((saved as Err<RuleSaved>).failure, isA<RuleUnsureFailure>());
    expect(backend.log, ['create new1'], reason: 'the old one stays while the new one is not certain');
  });

  for (final replacing in [null, _old]) {
    test('saved again after the list already showed it, it is there once (${replacing?.id})', () async {
      await rules().refresh('a1');
      backend
        ..loseCreateAnswer = true
        ..listFailure = const OfflineFailure();
      await rules().save('a1', _changed, replacing: replacing);
      backend.listFailure = null;
      await rules().refresh('a1');
      backend.createFailure = const RejectedFailure('Filter already exists');
      expect(await rules().save('a1', _changed, replacing: replacing), isA<Ok<RuleSaved>>());
      expect((await known())!.map((r) => r.id), unorderedEquals([if (replacing == null) 'f1', 'w1', 'new1']));
    });
  }

  test('the consent that fails offline created nothing, and does not say it may have', () async {
    await withoutPermission();
    h.consent.failure = const OfflineFailure();
    backend.listFailure = const OfflineFailure();
    expect((await rules().save('a1', _changed) as Err<RuleSaved>).failure, isA<OfflineFailure>());
  });

  test('an error thrown on the way is an answer too', () async {
    backend.writeGate = Future.error(StateError('keychain'))..ignore();
    expect((await rules().save('a1', _changed) as Err<RuleSaved>).failure, isA<UnexpectedFailure>());
  });

  test('an old Regola deleted without an answer is not said to be still there', () async {
    await rules().refresh('a1');
    backend.loseDeleteAnswer = true;
    final saved = await rules().save('a1', _changed, replacing: _old);
    expect((saved as Ok<RuleSaved>).value.oldKept, isFalse);
    expect(await known(), [MailRule.of('new1', _changed), _web]);
  });

  test('a Regola saved unchanged only reaches the mail already there', () async {
    await rules().save('a1', _old.content, replacing: _old, messageIds: ['m1']);
    expect(backend.log, isEmpty);
    expect(backend.applied, ['m1']);
    await pumpEventQueue();
    expect(mail.initialSyncs, 1, reason: 'the list shows what the Azioni did');
  });

  test('a Regola saved whose mail fails is saved, and says it', () async {
    backend.applyFailure = const OfflineFailure();
    final saved = await rules().save('a1', _changed, messageIds: ['m1']);
    expect((saved as Ok<RuleSaved>).value, const RuleSaved(mailFailed: true));
    expect(backend.log, ['create new1']);
  });

  group('Svuota Cestino and a Regola that deletes the mail already there (#378)', () {
    final deletes = RuleContent(from: 'a@b.it', delete: true);
    late MailSync sync;
    late Completer<void> applying;

    setUp(() async {
      mail
        ..deliver(msg('old', labelIds: const [trashLabelId]), signal: false)
        ..deliver(msg('m1'), signal: false)
        ..deliver(msg('m2'), signal: false);
      sync = getIt<MailSync>();
      await sync.syncAll();
      mail.beforeTrash = Completer();
      applying = Completer();
      backend.onApply = () => applying.future;
    });

    Future<Future<bool> Function()> confirmed() async {
      final emptied = sync.emptyTrash('a1');
      await pumpEventQueue();
      expect(mail.trashCalls, 1);
      return () => emptied;
    }

    Future<void> moved(String id, Future<bool> Function() emptied) async {
      mail
        ..changeElsewhere(id, placementAttribute, Placement.trash)
        ..beforeTrash!.complete();
      expect(await emptied(), isFalse);
      expect(mail.has(id), isTrue);
      expect(mail.has('old'), isFalse);
    }

    test('applied after the confirm: what it moves stays', () async {
      final emptied = await confirmed();
      applying.complete();
      await rules().save('a1', deletes, messageIds: ['m1']);
      expect(backend.applied, ['m1']);
      await moved('m1', emptied);
    });

    test('still being applied at the confirm: what it moves stays, also once it ended', () async {
      final saved = rules().save('a1', deletes, messageIds: ['m1']);
      await pumpEventQueue();
      final emptied = await confirmed();
      applying.complete();
      await saved;
      await moved('m1', emptied);
    });

    test('two at once: the end of one does not release the other', () async {
      final first = rules().save('a1', deletes, messageIds: ['m1']);
      await pumpEventQueue();
      final other = Completer<void>();
      backend.onApply = () => other.future;
      final second = rules().save('a1', RuleContent(from: 'c@d.it', delete: true), messageIds: ['m1', 'm2']);
      await pumpEventQueue();
      applying.complete();
      await first;
      await moved('m1', await confirmed());
      other.complete();
      await second;
    });

    for (final throws in [false, true]) {
      test('failed (throws: $throws), it holds nothing any more', () async {
        applying.complete();
        throws ? backend.onApply = (() async => throw StateError('no')) : backend.applyFailure = const OfflineFailure();
        await rules().save('a1', deletes, messageIds: ['m1']);
        mail
          ..changeElsewhere('m1', placementAttribute, Placement.trash)
          ..beforeTrash = null;
        expect(await sync.emptyTrash('a1'), isTrue);
        expect(mail.has('m1'), isFalse);
      });
    }
  });

  test('one that Postino cannot express is never changed nor deleted', () async {
    expect(() => rules().save('a1', _changed, replacing: _web), throwsArgumentError);
    expect(() => rules().delete('a1', _web), throwsArgumentError);
    expect(backend.log, isEmpty);
  });

  test('the first write asks for the permission, keeping Drive; the next one does not', () async {
    await withoutPermission(scopes: ['https://mail.google.com/', _drive]);
    expect(await rules().save('a1', _changed), isA<Ok<RuleSaved>>());
    expect((h.consent.lastLoginHint, h.consent.lastRules, h.consent.lastDrive), ('a1@example.com', true, true));
    expect((await OAuthTokens.read(h.keychain, 'a1'))!.scopes, containsAll([_drive, _filters]));
    await rules().delete('a1', _old);
    expect(h.consent.runs, 1);
    expect(backend.log, ['create new1', 'delete f1']);
  });

  test('the consent of the Spazio di sincronizzazione leaves the permission of the Regole (ADR 0026)', () async {
    await withoutPermission(scopes: ['https://mail.google.com/', _filters]);
    final before = h.keychain.values['oauth:a1'];
    h.consent.address = 'a1@example.com';
    await getIt<SyncSpaceRepository>().connect(SyncService.drive, confirmChange: (_, _) async => true);
    expect(h.keychain.values['oauth:a1'], before);
  });

  test('refused, nothing is written and the Account keeps its tokens', () async {
    await withoutPermission();
    h.consent.failure = const RulesScopeFailure();
    expect(await rules().save('a1', _changed), isA<Err<RuleSaved>>());
    expect(backend.log, isEmpty);
    expect((await OAuthTokens.read(h.keychain, 'a1'))!.refresh, 'r');
    expect((await getIt<AccountsRepository>().watchAccounts().first).single.status, AccountStatus.attivo);
  });

  test('a copy that another version wrote is read as none', () async {
    await rules().refresh('a1');
    final db = getIt<PostinoDatabase>();
    await db.customStatement("UPDATE device_settings SET value = '[{}]' WHERE key LIKE 'rules.%'");
    expect(await rules().watch('a1').first, isNull);
  });

  test('a list read before a write does not undo it', () async {
    await rules().refresh('a1');
    final gate = Completer<void>();
    backend.listGate = gate.future;
    final reading = rules().refresh('a1');
    await rules().delete('a1', _old);
    gate.complete();
    await reading;
    expect(await known(), [_web]);
  });
}
