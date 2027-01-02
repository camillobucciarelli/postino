// What SieveRules does with the scripts of a server in memory; `sieve_dovecot_test.dart` has the real one.
import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:postino/core/data/imap/imap_folders.dart';
import 'package:postino/core/data/sieve/sieve_connection.dart';
import 'package:postino/core/data/sieve/sieve_include.dart';
import 'package:postino/core/data/sieve/sieve_rules.dart';
import 'package:postino/core/domain/result.dart';
import 'package:postino/core/domain/rules/mail_rule.dart';
import 'package:postino/core/domain/rules/rule_content.dart';
import 'package:postino/core/domain/rules/rule_trait.dart';
import 'package:postino/core/domain/rules/rules_server.dart';
import 'package:postino/core/domain/rules/rules_status.dart';

import '../../../support/fake_platform.dart';
import '../../../support/fake_sieve_server.dart';
import '../../../support/recorded_imap_server.dart';
import '../../../support/rules_status_of.dart';

const _id = 'imap:ada@example.org';
const _writes = {'PUTSCRIPT', 'SETACTIVE'};

void main() {
  late FakeSieveServer server;
  late RecordedImapServer mail;
  late SieveRules rules;
  late FakeSecureStore keychain;
  var mailRefuses = false;
  final star = RuleContent(from: '@acme.com', star: true);

  setUp(() async {
    mailRefuses = false;
    server = await FakeSieveServer.start();
    addTearDown(server.stop);
    final port = server.port;
    mail = await RecordedImapServer.start((c) {
      if (mailRefuses && c.startsWith('LOGIN')) return ['NO [AUTHENTICATIONFAILED] no'];
      if (c.startsWith('LIST')) {
        return ['* LIST () "/" INBOX', '* LIST () "/" "Citt&AOA-"', r'* LIST (\Trash) "/" "Cestino"'];
      }
      if (c.startsWith('SELECT')) return ['* 0 EXISTS', '* OK [UIDVALIDITY 1] ok'];
      if (c.startsWith('UID SEARCH')) return ['* SEARCH'];
      return basics(c, capabilities: 'IMAP4rev1') ?? ['OK'];
    });
    addTearDown(mail.stop);
    keychain = FakeSecureStore();
    await mail.remember(keychain, _id);
    rules = SieveRules(
      SieveConnection(
        _id,
        'ada@example.org',
        keychain,
        server: () async => RulesServer(host: FakeSieveServer.host, port: port),
        connect: plainConnector,
        upgrade: server.upgrade,
        timeout: const Duration(seconds: 5),
      ),
    );
  });

  T ok<T>(Result<T> r) => (r as Ok<T>).value;
  Failure failure<T>(Result<T> r) => (r as Err<T>).failure;
  Future<RulesLink> link() async => ok(await statusOf(rules)).link;
  void activeIs(String text) {
    server.scripts['mio'] = utf8.encode(text);
    server.active = 'mio';
  }

  Iterable<String> writes() => server.names.where(_writes.contains);

  test('the first Regola activates the script of Postino when none is active; the others only change it', () async {
    final first = ok(await rules.create(star));
    expect(server.active, 'postino');
    ok(await rules.create(RuleContent(subject: 'x', markRead: true)));
    expect(ok(await rules.list()).first, first);
    expect(writes(), ['PUTSCRIPT', 'SETACTIVE', 'PUTSCRIPT', 'PUTSCRIPT']);
  });

  test('a double writes nothing', () async {
    final first = ok(await rules.create(star));
    expect(ok(await rules.create(RuleContent(from: 'ACME.com', star: true))), first);
    expect(writes(), ['PUTSCRIPT', 'SETACTIVE', 'PUTSCRIPT']);
  });

  test('the folder is the one of the Etichetta, or the Cestino by its role', () async {
    ok(await rules.create(RuleContent(subject: 'a', labelId: folderLabelId('Città'))));
    ok(await rules.create(RuleContent(subject: 'b', delete: true)));
    final script = utf8.decode(server.scripts['postino']!);
    expect(script, contains('{ fileinto "Città"; }'));
    expect(script, contains('{ fileinto "Cestino"; }'));
    final gone = await rules.create(RuleContent(subject: 'c', labelId: folderLabelId('Via')));
    expect(failure(gone), isA<RejectedFailure>());
    expect(utf8.decode(server.scripts['postino']!), script);
  });

  test('what another device wrote meanwhile is kept', () async {
    final first = ok(await rules.create(star));
    final elsewhere = server.scripts['postino']!;
    ok(await rules.delete(first.id));
    var lists = 0;
    // The other device writes after the first look of this one, while it finds the folder.
    server.before = (name) {
      if (name == 'LISTSCRIPTS' && ++lists == 2) server.scripts['postino'] = elsewhere;
    };
    ok(await rules.create(RuleContent(subject: 'x', delete: true)));
    expect(ok(await rules.list()), hasLength(2));
  });

  test('a script activated meanwhile is not replaced', () async {
    var lists = 0;
    server.before = (name) {
      if (name == 'LISTSCRIPTS' && ++lists == 2) activeIs('keep;');
    };
    expect(failure(await rules.create(star)), isA<RulesConfirmFailure>());
    expect(server.active, 'mio');
    expect(writes(), isEmpty);
  });

  test('without include, or with a script that cannot be read, nothing of theirs is touched', () async {
    activeIs('keep;');
    server.extensions = 'fileinto imap4flags';
    expect(await link(), RulesLink.blocked);
    expect(ok(await statusOf(rules)).obstacle, RulesObstacle.noInclude);
    server.extensions = 'fileinto imap4flags include';
    activeIs('keep');
    expect(await link(), RulesLink.blocked);
    expect(ok(await statusOf(rules)).obstacle, RulesObstacle.unreadableScript);
    expect(failure(await rules.activate(foreign: true)), isA<RejectedFailure>());
    expect(failure(await rules.create(star)), isA<RejectedFailure>());
    expect(writes(), isEmpty);
  });

  test('their script is checked before it is written; refused, it stays', () async {
    activeIs('keep;');
    server.answers['CHECKSCRIPT'] = 'NO "line 1: keep"\r\n';
    expect('${failure(await rules.activate(foreign: true))}', 'RejectedFailure(the server refused the script)');
    expect(writes(), isEmpty);
    server.answers.clear();
    ok(await rules.activate(foreign: true));
    ok(await rules.activate(foreign: true));
    expect(writes(), ['PUTSCRIPT']);
    expect(server.active, 'mio');
  });

  test('their script is not touched by who was not told of it', () async {
    activeIs('keep;');
    final before = [...server.scripts['mio']!];
    final asked = failure(await rules.activate(foreign: false));
    expect((asked as RulesConfirmFailure).foreign, isTrue);
    expect(writes(), isEmpty);
    expect(server.scripts.keys, ['mio']);
    expect(server.scripts['mio'], before);
    expect(server.active, 'mio');
  });

  test('another script made active by someone: off, then theirs calls Postino', () async {
    ok(await rules.create(star));
    activeIs('keep;');
    expect(await link(), RulesLink.off);
    ok(await rules.activate(foreign: true));
    expect(await link(), RulesLink.on);
    expect(SieveInclude.isIn(server.scripts['mio']!), isTrue);
  });

  test('no script active any more: off, and never turned on by itself', () async {
    ok(await rules.create(star));
    server.active = null;
    expect(await link(), RulesLink.off);
    expect(failure(await rules.create(RuleContent(subject: 'x', star: true))), isA<RulesConfirmFailure>());
    expect(server.active, isNull);
    ok(await rules.activate(foreign: true));
    expect(server.active, 'postino');
  });

  test('with the call gone the Regole can still be changed and deleted', () async {
    final first = ok(await rules.create(star));
    activeIs('keep;');
    expect(ok(await rules.update(first.id, RuleContent(subject: 'x', star: true))).id, first.id);
    ok(await rules.delete(first.id));
    expect(ok(await rules.list()).map((r) => r.editable), [false]);
    expect(await link(), RulesLink.confirm);
  });

  test('an active script that does nothing of its own has no row', () async {
    activeIs('# vuoto\r\n');
    expect(ok(await rules.list()), isEmpty);
  });

  test('what the server cannot do is said, and refused', () async {
    server.extensions = 'fileinto';
    expect(ok(await statusOf(rules)).unsupported, {
      RuleTraitKind.hasAttachment,
      RuleTraitKind.star,
      RuleTraitKind.markRead,
    });
    expect(failure(await rules.create(star)), isA<RejectedFailure>());
    expect(failure(await rules.create(RuleContent(subject: 'x'))), isA<RejectedFailure>());
    expect(writes(), isEmpty);
  });

  test('Ha allegato needs both mime and foreverypart', () async {
    for (final one in ['mime', 'foreverypart']) {
      server.extensions = 'fileinto imap4flags $one';
      expect(ok(await statusOf(rules)).unsupported, {RuleTraitKind.hasAttachment});
      expect(failure(await rules.create(RuleContent(hasAttachment: true, star: true))), isA<RejectedFailure>());
    }
    server.extensions = 'fileinto imap4flags mime foreverypart';
    expect(ok(await statusOf(rules)).unsupported, isEmpty);
  });

  test('the server looks for the sender only when a quoted string can carry it', () async {
    for (final from in ['ada@acme.com', 'a"b@acme.com', r'a\b@acme.com', '@acme.com', 'adà@acme.com']) {
      expect(ok(await rules.matching(RuleContent(from: from, star: true))), isEmpty);
    }
    expect(mail.commands.where((c) => c.startsWith('UID SEARCH')), [
      'UID SEARCH FROM "ada@acme.com" NOT DELETED',
      for (var i = 0; i < 4; i++) 'UID SEARCH ALL NOT DELETED',
    ]);
  });

  test('saved credentials that cannot be read are never quoted', () async {
    for (final key in keychain.values.keys.toList()) {
      keychain.values[key] = 'segreto-da-non-dire';
    }
    final unreadable = failure(await rules.list());
    expect(unreadable, isA<AuthFailure>());
    expect('$unreadable ${(unreadable as AuthFailure).reason}', isNot(contains('segreto')));
    expect(server.clear.toString(), isEmpty);
  });

  test('a service that does not answer is missing only if the mail works', () async {
    await server.stop();
    expect('${failure(await rules.list())}', 'RulesServerFailure(missing)');
    mailRefuses = true;
    expect(failure(await rules.list()), isA<AuthFailure>());
    await mail.stop();
    expect(failure(await rules.list()), isA<OfflineFailure>());
  });

  test('a login refused here and not by the mail is a problem of the service', () async {
    server.answers['AUTHENTICATE'] = 'NO\r\n';
    expect('${failure(await rules.list())}', 'RulesServerFailure(login)');
    mailRefuses = true;
    expect(failure(await rules.list()), isA<AuthFailure>());
  });

  test('the other problems of the service', () async {
    server.startTls = '';
    expect('${failure(await rules.list())}', 'RulesServerFailure(notEncrypted)');
    server.answers['GREETING'] = 'BYE (REFERRAL "sieve://x") ""\r\n';
    expect('${failure(await rules.list())}', 'RulesServerFailure(referred)');
    server.answers
      ..clear()
      ..['PUTSCRIPT'] = 'NO (QUOTA/MAXSIZE) "too big"\r\n';
    server.startTls = '"STARTTLS"\r\n';
    expect('${failure<MailRule>(await rules.create(star))}', 'RejectedFailure(the server refused the script: QUOTA)');
    expect(server.active, isNull);
  });
}
