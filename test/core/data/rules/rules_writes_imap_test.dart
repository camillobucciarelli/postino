// The writes of the Regole of an IMAP Account (#446) on a ManageSieve server in memory: what fails halfway, and two at once.
import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:postino/core/data/mail_store.dart';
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

import '../../../support/fake_sieve_server.dart';
import '../../../support/harness.dart';
import '../../../support/recorded_imap_server.dart';

const _id = 'imap:ada@example.org';
final _star = RuleContent(from: '@acme.com', star: true);
final _read = RuleContent(from: '@b.it', markRead: true);

void main() {
  late FakeSieveServer server;
  RulesRepository rules() => getIt<RulesRepository>();
  T ok<T>(Result<T> r) => (r as Ok<T>).value;
  Failure failure(Result<Object?> r) => (r as Err).failure;
  Future<List<MailRule>> kept() async => (await rules().watch(_id).first)!;
  Future<List<MailRule>> onServer() async {
    ok(await rules().refresh(_id));
    return kept();
  }

  setUp(() async {
    final h = await Harness.create();
    await getIt<MailStore>().addAccount(
      const Account(id: _id, address: 'ada@example.org', provider: ProviderKind.imap, color: 0, position: 0),
    );
    server = await FakeSieveServer.start();
    addTearDown(server.stop);
    final mail = await RecordedImapServer.start((c) => basics(c, capabilities: 'IMAP4rev1') ?? ['OK']);
    addTearDown(mail.stop);
    await mail.remember(h.keychain, _id);
    final port = server.port;
    getIt.registerSingleton<RulesBackend>(
      SieveRules(
        SieveConnection(
          _id,
          'ada@example.org',
          h.keychain,
          server: () async => RulesServer(host: FakeSieveServer.host, port: port),
          connect: plainConnector,
          upgrade: server.upgrade,
          timeout: const Duration(seconds: 5),
        ),
      ),
      instanceName: _id,
    );
  });

  group('the script of Postino cannot be turned on', () {
    for (final answer in ['NO "denied"\r\n', 'BYE "restarting"\r\n']) {
      test('the Regola is neither saved nor left there for later: $answer', () async {
        server.answers['SETACTIVE'] = answer;
        expect(failure(await rules().save(_id, _star)), isNot(isA<RulesConfirmFailure>()));
        expect(await onServer(), isEmpty);

        // The user changes their mind: only what they save now runs.
        server.answers.clear();
        ok(await rules().save(_id, _read));
        expect(server.active, 'postino');
        expect(ok(await rules().status(_id)).link, RulesLink.on);
        expect((await onServer()).single.content, _read);
      });
    }
  });

  group('a Regola written, whose answer got lost,', () {
    /// The write of the Regola, after the one that turns the script on, gets no answer; [meanwhile] happens then.
    void losing([void Function()? meanwhile]) {
      var puts = 0;
      server.before = (name) {
        if (name == 'PUTSCRIPT' && ++puts == 2) {
          server.lost['PUTSCRIPT'] = 'BYE "restarting"\r\n';
          meanwhile?.call();
        }
      };
    }

    void another() {
      server.scripts['mio'] = utf8.encode('keep;');
      server.active = 'mio';
    }

    test('is saved', () async {
      losing();
      ok(await rules().save(_id, _star));
      expect(await kept(), hasLength(1));
      expect(ok(await rules().status(_id)).link, RulesLink.on);
    });

    test('is not if another script came: asks for that one, then there is one', () async {
      losing(another);
      final needed = failure(await rules().save(_id, _star));
      expect((needed as RulesConfirmFailure).foreign, isTrue);
      // What is known here is true.
      expect(ok(await rules().status(_id)).link, RulesLink.off);
      expect((await kept()).where((r) => r.editable), hasLength(1));

      server.before = null;
      server.lost.clear();
      ok(await rules().save(_id, _star, confirmed: needed));
      expect(ok(await rules().status(_id)).link, RulesLink.on);
      expect((await onServer()).where((r) => r.editable).single.content, _star);
    });

    test('is not if a script came that cannot call it: nothing to confirm', () async {
      server.extensions = 'fileinto imap4flags';
      losing(another);
      expect(failure(await rules().save(_id, _star)), isNot(isA<RulesConfirmFailure>()));
      expect(ok(await rules().status(_id)).link, RulesLink.blocked);
    });
  });

  test('a confirmed save and «Riattiva» leave the status true', () async {
    server.scripts['mio'] = utf8.encode('keep;');
    server.active = 'mio';
    expect(ok(await rules().refresh(_id)).link, RulesLink.confirm);
    ok(await rules().save(_id, _star, confirmed: const RulesConfirmFailure(foreign: true)));
    final status = ok(await rules().status(_id));
    expect((status.link, status.foreign), (RulesLink.on, true));

    server.scripts['mio'] = utf8.encode('keep;');
    expect(ok(await rules().refresh(_id)).link, RulesLink.off);
    ok(await rules().activate(_id, foreign: true));
    expect(ok(await rules().status(_id)).link, RulesLink.on);
  });

  group('at once', () {
    test('two saves keep both Regole', () async {
      for (final saved in await Future.wait([rules().save(_id, _star), rules().save(_id, _read)])) {
        ok(saved);
      }
      expect(await kept(), hasLength(2));
      expect(await onServer(), hasLength(2));
    });

    test('a deletion, a confirmed save and «Riattiva» all happen', () async {
      ok(await rules().save(_id, _star));
      final old = (await kept()).single;
      server.active = null;
      final done = await Future.wait<Result<Object?>>([
        rules().delete(_id, old),
        rules().save(_id, _read, confirmed: const RulesConfirmFailure(foreign: false)),
        rules().activate(_id, foreign: false),
      ]).timeout(const Duration(seconds: 20));
      for (final one in done) {
        expect(one, isA<Ok<Object?>>());
      }
      expect((await onServer()).single.content, _read);
      expect(server.active, 'postino');
    });

    test('one that fails does not stop the next', () async {
      var puts = 0;
      server.before = (name) {
        if (name != 'PUTSCRIPT') return;
        ++puts == 1 ? server.answers['PUTSCRIPT'] = 'NO "denied"\r\n' : server.answers.clear();
      };
      final [first, second] = await Future.wait([rules().save(_id, _star), rules().save(_id, _read)]);
      expect(failure(first), isA<RejectedFailure>());
      ok(second);
      expect((await onServer()).single.content, _read);
    });
  });
}
