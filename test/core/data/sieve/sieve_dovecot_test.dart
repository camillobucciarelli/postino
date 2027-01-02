// The Regole of an IMAP Account against a real server: Dovecot with Pigeonhole. The mail is delivered with LMTP, so the
// scripts act on it as on real mail.
@Tags(['imap'])
library;

import 'dart:convert';

import 'package:enough_mail/enough_mail.dart' show ImapClient, MessageSequence;
import 'package:flutter_test/flutter_test.dart';
import 'package:postino/core/data/imap/imap_folders.dart';
import 'package:postino/core/data/imap/imap_message_parser.dart';
import 'package:postino/core/data/imap/imap_session.dart';
import 'package:postino/core/data/sieve/managesieve_client.dart';
import 'package:postino/core/data/sieve/sieve_connection.dart';
import 'package:postino/core/data/sieve/sieve_rules.dart';
import 'package:postino/core/domain/result.dart';
import 'package:postino/core/domain/rules/mail_rule.dart';
import 'package:postino/core/domain/rules/rule_content.dart';
import 'package:postino/core/domain/rules/rule_trait.dart';
import 'package:postino/core/domain/rules/rules_server.dart';
import 'package:postino/core/domain/rules/rules_status.dart';

import '../../../support/dovecot_server.dart';
import '../../../support/fake_platform.dart';
import '../../../support/rules_status_of.dart';

const _label = 'Lavoro/Città & «qui»';
const _pdf = '''
Content-Type: multipart/mixed; boundary="b"

--b
Content-Type: text/plain

ciao
--b
Content-Type: application/pdf
Content-Disposition: attachment; filename="a.pdf"
Content-Transfer-Encoding: base64

JVBERg==
--b--
''';

void main() {
  if (dovecotSkipReason case final reason?) {
    test('Dovecot', () {}, skip: reason);
    return;
  }

  late DovecotServer server;
  late String user;
  late FakeSecureStore keychain;
  late SieveRules rules;
  late ImapSession mail;
  var users = 0;

  setUpAll(() async => server = await DovecotServer.start());
  tearDownAll(() => server.stop());

  setUp(() async {
    user = 'ada${++users}@example.org';
    keychain = FakeSecureStore();
    await server.remember(keychain, 'imap:$user');
    rules = SieveRules(
      SieveConnection(
        'imap:$user',
        user,
        keychain,
        server: () async => RulesServer(host: DovecotServer.host, port: server.sievePort),
        onBadCertificate: (_) => true,
      ),
    );
    mail = ImapSession('imap:$user', user, keychain, onBadCertificate: (_) => true);
    addTearDown(mail.close);
    await mail.run((c) => c.createMailbox(_label));
  });

  T ok<T>(Result<T> r) => switch (r) {
    Ok(:final value) => value,
    Err(:final failure) => throw TestFailure('$failure\n${server.log}'),
  };

  Future<T> sieve<T>(Future<T> Function(ManageSieveClient c) body) async {
    final c = await ManageSieveClient.open(DovecotServer.host, server.sievePort, onBadCertificate: (_) => true);
    await c.authenticate(user, server.password);
    try {
      return await body(c);
    } finally {
      await c.logout();
    }
  }

  Future<void> deliver(String subject, {String from = 'Bea <bea@acme.com>', String to = 'x@y.org', String? body}) =>
      server.deliver(user, 'From: $from\nTo: $to\nSubject: $subject\nMIME-Version: 1.0\n${body ?? '\nciao\n'}');

  /// The messages of [path]: their subject, then `*` if they have the Stella and `+` if read.
  Future<List<String>> folder(String path) => mail.run((ImapClient c) async {
    final box = await c.selectMailboxByPath(path);
    if (box.messagesExists == 0) return [];
    final r = await c.fetchRecentMessages(messageCount: 50, criteria: '(FLAGS BODY.PEEK[HEADER])');
    return [for (final m in r.messages) '${m.decodeSubject()}${m.isFlagged ? '*' : ''}${m.isSeen ? '+' : ''}']..sort();
  });

  final work = RuleContent(from: 'acme.com', labelId: folderLabelId(_label));

  test('a server with everything: nothing to confirm, nothing missing', () async {
    expect(ok(await statusOf(rules)), const RulesStatus(link: RulesLink.on));
    expect(ok(await rules.list()), isEmpty);
  });

  test('a Regola is created, read back, acts on the mail, is changed and deleted', () async {
    final made = ok(await rules.create(work));
    expect(made, MailRule.of(made.id, rules.kept(work)));
    expect(ok(await rules.list()), [made]);

    await deliver('uno');
    await deliver('altro', from: 'x@notacme.com');
    await deliver('sotto', from: 'x@mail.acme.com');
    expect(await folder(_label), ['uno']);
    expect(await folder('INBOX'), ['altro', 'sotto']);

    final other = ok(await rules.create(RuleContent(subject: 'zzz', star: true)));
    final changed = ok(await rules.update(made.id, RuleContent(subject: 'Perché "no" \\ 100%', delete: true)));
    expect(ok(await rules.list()), [changed, other]);
    await deliver('=?utf-8?Q?RE=3A_perch=C3=A9_=22No=22_=5C_100=25!?=');
    await deliver('due');
    expect(await folder('Trash'), ['RE: perché "No" \\ 100%!']);
    expect(await folder('INBOX'), ['altro', 'due', 'sotto']);

    expect(await rules.delete(changed.id), isA<Ok<void>>());
    expect(await rules.delete(changed.id), isA<Ok<void>>());
    expect(ok(await rules.list()), [other]);
    expect(await rules.update(changed.id, work), isA<Err<MailRule>>());
    expect(server.scriptErrorsOf(user), isEmpty);
  });

  test('attachment, star and read, and the flags of one Regola on the copy filed by another', () async {
    ok(await rules.create(RuleContent(hasAttachment: true, labelId: folderLabelId(_label))));
    ok(await rules.create(RuleContent(to: 'me@example.org', star: true)));
    ok(await rules.create(RuleContent(subject: 'avviso', markRead: true)));

    await deliver('avviso pdf', to: 'z@z.it, Me <ME@example.org>', body: _pdf);
    await deliver('senza', to: 'me@example.org');
    await deliver('avviso solo');
    await deliver('niente');
    expect(await folder(_label), ['avviso pdf*+']);
    expect(await folder('INBOX'), ['avviso solo+', 'niente', 'senza*']);
    expect(server.scriptErrorsOf(user), isEmpty);
  });

  test('Ha allegato is what the app calls an attachment, for the script and for the mail already there', () async {
    String part(String headers, [String body = 'JVBERg==']) => '--b\n$headers\n\n$body\n';
    String mixed(List<String> parts) => 'Content-Type: multipart/mixed; boundary="b"\n\n${parts.join()}--b--\n';
    String one(String headers, [String body = 'JVBERg==']) =>
        mixed([part('Content-Type: text/plain'), part(headers, body)]);
    const pdf = 'Content-Type: application/pdf\nContent-Transfer-Encoding: base64\n';
    const inline = '${pdf}Content-Disposition: inline;';
    const message = 'Content-Type: message/rfc822';
    // By subject: the message, and whether it has an attachment.
    final cases = {
      'inline with a name': (one('$inline filename="a.pdf"'), true),
      'inline with a name, empty': (one('$inline filename="a.pdf"', ''), true),
      'image of a signature': (one('${pdf}Content-ID: <x>\nContent-Disposition: inline; filename="a.png"'), false),
      'Content-ID, but marked': (one('${pdf}Content-ID: <x>\nContent-Disposition: attachment; filename="a"'), true),
      'name only in Content-Type': (one('Content-Type: application/pdf; name="a.pdf"'), true),
      'name only in Content-Type, Content-ID': (one('Content-Type: image/png; name="a"\nContent-ID: <x>'), false),
      'marked, no name': (one('${pdf}Content-Disposition: ATTACHMENT'), true),
      'RFC 2231': (one("$inline filename*=UTF-8''citt%C3%A0.pdf"), true),
      'RFC 2231 in pieces': (one("$inline\n filename*0*=UTF-8''citt%C3%A0;\n filename*1=b.pdf"), true),
      'RFC 2231 in Content-Type': (one("Content-Type: application/pdf;\n name*=UTF-8''citt%C3%A0.pdf"), true),
      'RFC 2047': (one('$inline filename="=?utf-8?Q?citt=C3=A0?="'), true),
      'empty name': (one('$inline filename=""'), false),
      'empty name, one in Content-Type': (
        one('Content-Type: text/plain; name="a"\nContent-Disposition: inline; filename=""'),
        false,
      ),
      'text only': ('\nciao\n', false),
      'the whole message is a file': ('${pdf}Content-Disposition: inline; filename="a.pdf"\n\nJVBERg==\n', true),
      'a name on the multipart': (
        'Content-Type: multipart/mixed; boundary="b"; name="x"\nContent-Disposition: attachment\n\n'
            '${part('Content-Type: text/plain')}--b--\n',
        false,
      ),
      'a forwarded message without attachments': (one(message, 'Subject: x\n\nciao'), false),
      // The app does not count these two, Sieve cannot leave them out.
      'an attachment of a forwarded message': (one(message, 'Subject: x\n$_pdf'), true),
      'marked, no name and empty': (one('${pdf}Content-Disposition: attachment', ''), true),
    };
    final rule = RuleContent(hasAttachment: true, star: true);
    ok(await rules.create(rule));
    for (final MapEntry(key: subject, value: (body, _)) in cases.entries) {
      await deliver(subject, body: body);
    }
    final ids = ok(await rules.matching(rule)).toSet();
    final wanted = {for (final MapEntry(:key, value: (_, attached)) in cases.entries) key: (attached, attached)};
    final found = await mail.run((c) async {
      final box = await c.selectMailboxByPath('INBOX');
      final r = await c.uidFetchMessages(MessageSequence.fromAll(), '(UID FLAGS BODY.PEEK[HEADER])');
      return {
        for (final m in r.messages)
          m.decodeSubject()!: (m.isFlagged, ids.contains('INBOX/${box.uidValidity}/${m.uid}')),
      };
    });
    expect(found, wanted);
    expect(server.scriptErrorsOf(user), isEmpty);
  });

  test('two attachments, with conditions on the message and every Azione: one copy', () async {
    final two =
        'Content-Type: multipart/mixed; boundary="b"\n\n'
        '${'--b\nSubject: avviso\nContent-Type: application/pdf; name="a.pdf"\n\nx\n' * 2}--b--\n';
    final all = RuleContent(
      from: 'acme.com',
      subject: 'avviso',
      hasAttachment: true,
      labelId: work.labelId,
      star: true,
      markRead: true,
    );
    ok(await rules.create(all));
    await deliver('avviso due file', body: two);
    await deliver('avviso senza');
    // The parts have the Subject, the message does not.
    await deliver('altro', body: two);
    await deliver('avviso di altri', from: 'x@y.org', body: two);
    expect(await folder(_label), ['avviso due file*+']);
    expect(await folder('INBOX'), ['altro', 'avviso di altri', 'avviso senza']);
    expect(ok(await rules.matching(all)), isEmpty);
    expect(server.scriptErrorsOf(user), isEmpty);
  });

  test('two Regole that file the same message leave a copy in each folder', () async {
    ok(await rules.create(work));
    ok(await rules.create(RuleContent(subject: 'via', delete: true)));
    await deliver('via');
    expect(await folder(_label), ['via']);
    expect(await folder('Trash'), ['via']);
    expect(await folder('INBOX'), isEmpty);
  });

  test('Archivia makes the folder when there is none', () async {
    ok(await rules.create(RuleContent(subject: 'vecchio', archive: true)));
    await deliver('vecchio');
    expect(await folder('Archivio'), ['vecchio']);
  });

  group('with the script of someone else active', () {
    const theirs =
        'require ["fileinto"]; # mio\n'
        '# rule:[lista]\n'
        'if header :contains "Subject" "lista" { fileinto "Trash"; stop; }\n'
        'stop;\n';

    setUp(
      () => sieve((c) async {
        await c.putScript('webmail', utf8.encode(theirs));
        await c.setActive('webmail');
      }),
    );
    final added = theirs.replaceFirst('# rule', 'require ["include"]; include :personal :optional "postino";\n# rule');
    Future<String> active() => sieve((c) async => utf8.decode(await c.getScript('webmail')));

    test('a Regola waits for the confirmation and writes nothing; then both act, in spite of their stop', () async {
      expect(ok(await statusOf(rules)).link, RulesLink.confirm);
      expect(ok(await rules.list()).single.editable, isFalse);
      expect((await rules.create(work) as Err).failure, isA<RulesConfirmFailure>());
      expect(await active(), theirs);
      expect(await sieve((c) => c.listScripts()), [(name: 'webmail', active: true)]);

      ok(await rules.activate(foreign: true));
      expect(await active(), added);
      final made = ok(await rules.create(work));
      expect(await active(), added);
      expect([for (final r in ok(await rules.list())) r.id], [made.id, SieveRules.foreignId]);

      await deliver('uno');
      await deliver('lista', from: 'l@lista.org');
      await deliver('altro', from: 'x@y.org');
      expect(await folder(_label), ['uno']);
      expect(await folder('Trash'), ['lista']);
      expect(await folder('INBOX'), ['altro']);
    });

    test('the star reaches what stays in the posta in arrivo and what their script files', () async {
      ok(await rules.activate(foreign: true));
      ok(await rules.create(RuleContent(from: 'acme.com', star: true)));
      await deliver('uno');
      await deliver('lista');
      expect(await folder('INBOX'), ['uno*']);
      expect(await folder('Trash'), ['lista*']);
    });

    test('the call taken away from outside: said, and put back only when asked', () async {
      ok(await rules.activate(foreign: true));
      ok(await rules.create(work));
      await sieve((c) => c.putScript('webmail', utf8.encode(theirs)));

      expect(ok(await statusOf(rules)).link, RulesLink.off);
      expect((await rules.create(RuleContent(subject: 'x', star: true)) as Err).failure, isA<RulesConfirmFailure>());
      await deliver('prima');
      expect(await folder('INBOX'), ['prima']);

      ok(await rules.activate(foreign: true));
      expect(ok(await statusOf(rules)).link, RulesLink.on);
      await deliver('dopo');
      expect(await folder(_label), ['dopo']);
    });
  });

  test('a script of Postino changed elsewhere is shown, and never written over', () async {
    final made = ok(await rules.create(work));
    final changed = await sieve((c) async {
      final text = '${utf8.decode(await c.getScript('postino'))}keep;\r\n';
      await c.putScript('postino', utf8.encode(text));
      return text;
    });
    expect(ok(await statusOf(rules)).link, RulesLink.unreadable);
    expect(ok(await rules.list()).single.id, SieveRules.foreignId);
    for (final r in [
      await rules.create(RuleContent(subject: 'x', star: true)),
      await rules.update(made.id, work),
      await rules.delete(made.id),
      await rules.activate(foreign: true),
    ]) {
      expect(r, isA<Err<Object?>>());
    }
    expect(await sieve((c) async => utf8.decode(await c.getScript('postino'))), changed);
  });

  test('the mail already there: what matches, then the Azioni once', () async {
    await deliver('avviso uno', body: _pdf);
    await deliver('avviso due');
    await deliver('avviso tre', from: 'x@notacme.com', body: _pdf);
    Future<int> count(RuleContent c) async => ok(await rules.matching(c)).length;
    expect(await count(RuleContent(subject: 'AVVISO', star: true)), 3);
    expect(await count(RuleContent(hasAttachment: true, star: true)), 2);
    expect(await count(RuleContent(from: 'bea@acme.com', star: true)), 2);
    expect(await count(RuleContent(from: 'acme.com', to: 'x@y.org', star: true)), 2);

    final once = RuleContent(from: 'acme.com', hasAttachment: true, labelId: work.labelId, star: true, markRead: true);
    ok(await rules.apply(once, ok(await rules.matching(once))));
    expect(await folder(_label), ['avviso uno*+']);
    expect(await folder('INBOX'), ['avviso due', 'avviso tre']);
  });

  test('only ASCII letters are the same in both cases, for the script and for the mail already there', () async {
    // Each Regola, with the mail it takes and the one it leaves, as subject and sender.
    final cases = {
      RuleContent(subject: 'città', star: true): (
        [('La città', 'a@x.it'), ('CITtà', 'a@x.it')],
        [('CITTÀ', 'a@x.it'), ('Citta', 'a@x.it')],
      ),
      RuleContent(subject: 'Avviso È', star: true): ([('AVVISO È ora', 'a@x.it')], [('avviso è ora', 'a@x.it')]),
      RuleContent(from: 'adà@Casa.it', star: true): ([('uno', 'ADà@CASA.it')], [('due', 'adÀ@casa.it')]),
      RuleContent(from: 'perù.it', star: true): ([('tre', 'a@PERù.IT')], [('quattro', 'a@PERÙ.it')]),
    };
    for (final MapEntry(key: rule, value: (taken, left)) in cases.entries) {
      final made = ok(await rules.create(rule));
      for (final (subject, from) in [...taken, ...left]) {
        await deliver(subject, from: from);
      }
      expect(await folder('INBOX'), unorderedEquals([for (final m in taken) '${m.$1}*', for (final m in left) m.$1]));
      expect(ok(await rules.matching(rule)), hasLength(taken.length), reason: '$rule');
      await rules.delete(made.id);
      await mail.run((c) async {
        await c.selectMailboxByPath('INBOX');
        await c.store(MessageSequence.fromAll(), [r'\Deleted']);
        await c.expunge();
      });
    }
  });

  test('the addresses of the mail already there are read as the server reads them', () async {
    const headers = {
      'commento': 'bea@acme.com (Bea)',
      'dentro': 'Bea (di Acme) <bea@acme.com> (ufficio)',
      'due mittenti': 'Ada <ada@y.org>, Bea <bea@acme.com>',
      'nome': '"bea@acme.com" <x@altro.it>',
      'solo commento': 'x@altro.it (bea@acme.com)',
    };
    final from = RuleContent(from: 'bea@acme.com', star: true);
    final to = RuleContent(to: 'bea@acme.com', markRead: true);
    for (final rule in [from, to]) {
      ok(await rules.create(rule));
    }
    for (final MapEntry(key: subject, value: address) in headers.entries) {
      await deliver('da $subject', from: address);
      await deliver('a $subject', from: 'x@y.org', to: address);
    }
    await deliver('a gruppo', from: 'x@y.org', to: 'amici: bea@acme.com, x@y.org;');
    final inbox = await folder('INBOX');
    expect(inbox.where((m) => m.endsWith('*')), ['da commento*', 'da dentro*', 'da due mittenti*']);
    expect(inbox.where((m) => m.endsWith('+')), ['a commento+', 'a dentro+', 'a due mittenti+', 'a gruppo+']);
    expect(ok(await rules.matching(from)), hasLength(3));
    expect(ok(await rules.matching(to)), hasLength(4));
  });

  test('a message that left the inbox after the count is left alone', () async {
    await deliver('resta');
    await deliver('via');
    final once = RuleContent(from: 'acme.com', star: true);
    final ids = ok(await rules.matching(once));
    final moved = await mail.run((c) async {
      await c.selectMailboxByPath('INBOX');
      await c.move(MessageSequence.fromId(2), targetMailboxPath: _label);
      final box = await c.selectMailboxByPath(_label);
      return imapMessageId(_label, box.uidValidity!, 1);
    });
    // By its old id and by the one it has now.
    ok(await rules.apply(once, [...ids, moved]));
    expect(await folder('INBOX'), ['resta*']);
    expect(await folder(_label), ['via']);
  });

  test('a large script goes up and comes back byte for byte', () async {
    final large = utf8.encode('# ${'è' * 400}\r\n' * 600);
    expect(
      await sieve((c) async {
        await c.putScript('grande', large);
        return c.getScript('grande');
      }),
      large,
    );
  });

  test('a wrong password and no certificate', () async {
    final strict = SieveRules(
      SieveConnection(
        'imap:$user',
        user,
        keychain,
        server: () async => RulesServer(host: DovecotServer.host, port: server.sievePort),
      ),
    );
    final untrusted = (await strict.list() as Err).failure;
    expect((untrusted as RulesServerFailure).problem, RulesServerProblem.untrusted);
    await server.remember(keychain, 'imap:$user', password: '${server.password}!');
    expect((await rules.list() as Err).failure, isA<AuthFailure>());
  });

  test('a server without mime, imap4flags and include says what it cannot do', () async {
    final poor = await DovecotServer.start(without: {'mime', 'foreverypart', 'imap4flags', 'include'});
    addTearDown(poor.stop);
    await poor.remember(keychain, 'imap:$user');
    final here = SieveRules(
      SieveConnection(
        'imap:$user',
        user,
        keychain,
        server: () async => RulesServer(host: DovecotServer.host, port: poor.sievePort),
        onBadCertificate: (_) => true,
      ),
    );
    expect(
      ok(await statusOf(here)),
      const RulesStatus(
        link: RulesLink.on,
        unsupported: {RuleTraitKind.hasAttachment, RuleTraitKind.star, RuleTraitKind.markRead},
      ),
    );
    expect((await here.create(RuleContent(from: 'a@b.it', star: true)) as Err).failure, isA<RejectedFailure>());
    expect(ok(await here.list()), isEmpty);
    expect(ok(await here.create(RuleContent(from: 'a@b.it', delete: true))).editable, isTrue);
  });
}
