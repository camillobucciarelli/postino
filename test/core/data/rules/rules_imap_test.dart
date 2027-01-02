// The Regole of an IMAP Account (#446): what the server says, the confirmation before its script changes, the server
// given by hand; then the whole way against a real Dovecot.
import 'dart:async';
import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:postino/core/data/mail_store.dart';
import 'package:postino/core/data/postino_database.dart';
import 'package:postino/core/data/rules/rules_backend_factory.dart';
import 'package:postino/core/data/sieve/managesieve_client.dart';
import 'package:postino/core/data/sieve/sieve_connection.dart';
import 'package:postino/core/data/sieve/sieve_rules.dart';
import 'package:postino/core/domain/account.dart';
import 'package:postino/core/domain/result.dart';
import 'package:postino/core/domain/rules/mail_rule.dart';
import 'package:postino/core/domain/rules/rule_content.dart';
import 'package:postino/core/domain/rules/rules_backend.dart';
import 'package:postino/core/domain/rules/rules_repository.dart';
import 'package:postino/core/domain/rules/rules_server.dart';
import 'package:postino/core/domain/rules/rules_status.dart';
import 'package:postino/main.dart';

import '../../../support/dovecot_server.dart';
import '../../../support/fake_sieve_rules.dart';
import '../../../support/harness.dart';

const _confirm = RulesStatus(link: RulesLink.confirm, foreign: true);
const _server = RulesServer(host: 'sieve.example.org', port: 2000);
final _star = RuleContent(from: '@acme.com', star: true);

void main() {
  late Harness h;
  late FakeSieveRules backend;
  RulesRepository rules() => getIt<RulesRepository>();
  Failure failure(Result<Object?> r) => (r as Err).failure;

  setUp(() async {
    h = await Harness.create();
    await h.addAccount('a1', provider: ProviderKind.imap);
    backend = FakeSieveRules()..status = _confirm;
    getIt.registerSingleton<RulesBackend>(backend, instanceName: 'a1');
  });

  Account account(ProviderKind provider) =>
      Account(id: accountIdOf(provider, 'a@b.it'), address: 'a@b.it', provider: provider, color: 0, position: 0);

  test('every Provider but iCloud may have Regole; an IMAP one has no page for them', () {
    expect(
      [
        for (final p in ProviderKind.values)
          if (rules().supports(account(p))) p,
      ],
      [ProviderKind.gmail, ProviderKind.microsoft, ProviderKind.imap],
    );
    expect(rules().webPage(account(ProviderKind.imap)), isNull);
  });

  test('a save that needs the confirmation writes nothing; confirmed, the server runs them first', () async {
    final needed = failure(await rules().save('a1', _star)) as RulesConfirmFailure;
    expect(needed.foreign, isTrue);
    expect(backend.log, isEmpty);
    expect(await rules().save('a1', _star, confirmed: needed), isA<Ok<Object>>());
    expect(backend.log, ['activate foreign: true', 'create new1']);
  });

  test('the yes to one thing is not a yes to changing the script of someone else', () async {
    final asked = await rules().save('a1', _star, confirmed: const RulesConfirmFailure(foreign: false));
    expect((failure(asked) as RulesConfirmFailure).foreign, isTrue);
    expect(backend.log, isEmpty);
  });

  test('the status is asked once, also when there is no service, and again offline', () async {
    backend.listFailure = const OfflineFailure();
    expect(failure(await rules().status('a1')), isA<OfflineFailure>());
    backend.listFailure = const RulesServerFailure(RulesServerProblem.missing);
    expect(failure(await rules().status('a1')), isA<RulesServerFailure>());
    expect(failure(await rules().status('a1')), isA<RulesServerFailure>());
    expect(backend.reads, 2);
    backend.listFailure = null;
    // Another server may have it.
    await rules().setServer('a1', _server);
    expect(await rules().status('a1'), isA<Ok<RulesStatus>>().having((r) => r.value, 'status', _confirm));
  });

  test('what the server before was still answering does not count for the new one', () async {
    final gate = Completer<void>();
    backend
      ..rules.add(MailRule.of('old', _star))
      ..listGate = gate.future;
    final before = rules().refresh('a1');
    await pumpEventQueue();
    await rules().setServer('a1', _server);
    gate.complete();
    await before;
    expect(await rules().watch('a1').first, isNull);
    await rules().status('a1');
    expect(backend.reads, 2);
  });

  test('the server given by hand is kept here, goes back to the one of the mail, and goes with the Account', () async {
    Future<RulesServer?> kept() => rules().watchServer('a1').first;
    Future<Object?> rows() async =>
        (await getIt<PostinoDatabase>()
                .customSelect("SELECT count(*) AS n FROM device_settings WHERE key LIKE 'rules.server.%'")
                .getSingle())
            .data['n'];
    expect(await kept(), isNull);
    await rules().setServer('a1', _server);
    expect(await kept(), _server);
    await rules().setServer('a1', null);
    expect(await kept(), isNull);
    await rules().setServer('a1', _server);
    await getIt<MailStore>().removeAccount('a1', at: h.clock.now());
    expect(await rows(), 0);
    await rules().setServer('a1', _server);
    expect(await rows(), 0);
  });

  group('with Dovecot', () {
    late DovecotServer dovecot;
    const address = 'ada@example.org';
    final id = accountIdOf(ProviderKind.imap, address);

    setUpAll(() async => dovecot = await DovecotServer.start());
    tearDownAll(() => dovecot.stop());

    setUp(() async {
      await getIt<MailStore>().addAccount(
        Account(id: id, address: address, provider: ProviderKind.imap, color: 0, position: 1),
      );
      await dovecot.remember(h.keychain, id);
      await rules().setServer(id, RulesServer(host: DovecotServer.host, port: dovecot.sievePort));
    });

    test('the backend goes to the server given by hand, and refuses a certificate that is not valid', () async {
      expect(rulesBackendFor(id), isA<SieveRules>());
      final refused = failure(await rules().refresh(id));
      expect((refused as RulesServerFailure).problem, RulesServerProblem.untrusted);
    });

    test('over the script of someone else: confirmed, created, read again, deleted', () async {
      const theirs = 'require ["fileinto"];\nif header :contains "Subject" "lista" { fileinto "Trash"; }\n';
      Future<T> sieve<T>(Future<T> Function(ManageSieveClient c) body) async {
        final c = await ManageSieveClient.open(DovecotServer.host, dovecot.sievePort, onBadCertificate: (_) => true);
        await c.authenticate(address, dovecot.password);
        try {
          return await body(c);
        } finally {
          await c.logout();
        }
      }

      Future<String> active() => sieve((c) async => utf8.decode(await c.getScript('webmail')));
      await sieve((c) async {
        await c.putScript('webmail', utf8.encode(theirs));
        await c.setActive('webmail');
      });
      getIt.registerSingleton<RulesBackend>(
        SieveRules(
          SieveConnection(
            id,
            address,
            h.keychain,
            server: () => rules().watchServer(id).first,
            onBadCertificate: (_) => true,
          ),
        ),
        instanceName: id,
      );
      expect(((await rules().refresh(id)) as Ok<RulesStatus>).value, _confirm);

      final needed = failure(await rules().save(id, _star)) as RulesConfirmFailure;
      expect(await active(), theirs);
      expect(await rules().save(id, _star, confirmed: needed), isA<Ok<Object>>());
      expect(
        await active(),
        theirs.replaceFirst('\n', '\nrequire ["include"]; include :personal :optional "postino";\n'),
      );

      final known = (await rules().watch(id).first)!;
      expect(await rules().refresh(id), isA<Ok<RulesStatus>>().having((r) => r.value.link, 'link', RulesLink.on));
      final read = (await rules().watch(id).first)!;
      expect(read.where((MailRule r) => r.editable), known.where((r) => r.editable));
      expect(read.last.editable, isFalse);

      await rules().delete(id, read.first);
      await rules().refresh(id);
      expect((await rules().watch(id).first)!.single.editable, isFalse);
    });
  }, skip: dovecotSkipReason);
}
