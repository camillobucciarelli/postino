// The Regole of a Microsoft Account over a MockClient (#445): what Outlook's rules say, and the calls that change them.
import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:postino/core/data/microsoft/graph_rules.dart';
import 'package:postino/core/domain/result.dart';
import 'package:postino/core/domain/rules/mail_rule.dart';
import 'package:postino/core/domain/rules/rule_content.dart';
import 'package:postino/core/domain/rules/rule_trait.dart';

import '../../../support/fake_platform.dart';
import '../../../support/graph_recorded.dart';

typedef _Json = Map<String, Object?>;

_Json _address(String a, [String? name]) => {
  'emailAddress': {'name': name ?? a, 'address': a},
};

_Json _rule(String id, {_Json? conditions, _Json? actions, int sequence = 1, _Json more = const {}}) => {
  'id': id,
  'displayName': 'x',
  'sequence': sequence,
  'isEnabled': true,
  'hasError': false,
  'isReadOnly': false,
  'conditions':
      conditions ??
      {
        'fromAddresses': [_address('ada@acme.com')],
      },
  'actions': actions ?? {'markAsRead': true, 'stopProcessingRules': false},
  ...more,
};

/// Outlook with [rules] and, in the posta in arrivo, [inbox].
class _Outlook(List<_Json> rules, {final List<_Json> inbox = const [], bool hasArchive = true}) {
  this : rules = [...rules], archive = hasArchive ? 'f-archive' : null;

  final List<_Json> rules;
  String? archive;
  bool allowed = true;
  final writes = <(String, String, _Json)>[];

  late final backend = GraphRules(
    graphAccount,
    graphKeychain(),
    MockClient(_handle),
    FakeClock(DateTime.utc(2026, 3)),
    client: graphTestClient,
    sleep: (_) async {},
  );

  Future<http.Response> _handle(http.Request r) async {
    if (r.url.host == tokenHost) return graphFixture('token_refresh');
    final body = r.body.isEmpty ? <String, Object?>{} : jsonDecode(r.body) as _Json;
    final path = graphPath(r).split('/');
    if (r.method != 'GET') writes.add((r.method, path.join('/'), body));
    switch (path) {
      case ['mailFolders', 'inbox', 'messageRules', ...final rest]:
        if (!allowed) {
          return graphJson({
            'error': {'code': 'ErrorAccessDenied'},
          }, 403);
        }
        final at = rules.indexWhere((e) => e['id'] == rest.firstOrNull);
        if (rest.isNotEmpty && at < 0) return graphFixture('not_found');
        switch (r.method) {
          case 'POST':
            rules.add({..._rule('new'), ...body});
            return graphJson(rules.last, 201);
          case 'PATCH':
            rules[at] = {...rules[at], ...body};
            return graphJson(rules[at]);
          case 'DELETE':
            rules.removeAt(at);
            return http.Response('', 204);
        }
        return graphJson(rest.isEmpty ? {'value': rules} : rules[at]);
      case ['mailFolders', 'inbox', 'messages']:
        return graphJson({'value': inbox});
      case ['mailFolders'] when r.method == 'POST':
        archive = 'f-new-archive';
        return graphJson({'id': archive, 'displayName': body['displayName']}, 201);
      case ['mailFolders', 'archive']:
        return archive == null ? graphFixture('not_found') : graphJson({'id': archive});
      case ['mailFolders', final name]:
        return graphJson({'id': 'f-$name'});
      default:
        return graphJson({});
    }
  }

  Future<MailRule> read() async => (await backend.list() as Ok<List<MailRule>>).value.single;
}

_Json _message(
  String id, {
  String from = 'ada@acme.com',
  String to = 'me@x.it',
  String cc = 'c@x.it',
  bool attached = false,
}) => {
  'id': id,
  'conversationId': 't',
  'from': _address(from),
  'toRecipients': [_address(to)],
  'ccRecipients': [_address(cc)],
  'subject': 'La Fattura di marzo',
  'receivedDateTime': '2026-02-01T10:00:00Z',
  'hasAttachments': attached,
};

void main() {
  group('what a rule says', () {
    final all = RuleContent(
      from: 'ada@acme.com',
      to: '@x.it',
      subject: 'fattura',
      hasAttachment: true,
      labelId: 'f-viaggi',
      star: true,
      markRead: true,
    );

    for (final (name, content) in [
      ('conditions and Azioni', all),
      ('Archivia', RuleContent(from: '@acme.com', archive: true)),
      ('Elimina', RuleContent(to: 'me@x.it', delete: true)),
    ]) {
      test('$name: written, it reads back the same', () async {
        final outlook = _Outlook([]);
        final created = (await outlook.backend.create(content) as Ok<MailRule>).value;
        expect((created.editable, created.content), (true, content));
        expect(await outlook.read(), created);
      });
    }

    test('properties not used may come as null, false or empty, the address with a name and in capitals', () async {
      final rule = await _Outlook([
        _rule(
          'r',
          conditions: {
            'fromAddresses': [_address('Ada@Acme.com', 'Ada')],
            'subjectContains': <String>[],
            'hasAttachments': null,
            'isSigned': false,
          },
        ),
      ]).read();
      expect(rule, MailRule.of('r', RuleContent(from: 'ada@acme.com', markRead: true)));
    });

    for (final (name, rule) in [
      ('turned off', _rule('r', more: {'isEnabled': false})),
      ('read-only', _rule('r', more: {'isReadOnly': true})),
      ('in error', _rule('r', more: {'hasError': true})),
      (
        'with an exception',
        _rule(
          'r',
          more: {
            'exceptions': {
              'subjectContains': ['a'],
            },
          },
        ),
      ),
      ('without conditions', _rule('r', conditions: {})),
      (
        'from two senders',
        _rule(
          'r',
          conditions: {
            'senderContains': ['@a.it', '@b.it'],
          },
        ),
      ),
      (
        'from a part of a name',
        _rule(
          'r',
          conditions: {
            'senderContains': ['ada@acme.com'],
          },
        ),
      ),
      ('with a condition of its own', _rule('r', conditions: {'importance': 'high'})),
      (
        'with another category',
        _rule(
          'r',
          actions: {
            'assignCategories': ['Lavoro'],
          },
        ),
      ),
      (
        'that forwards',
        _rule(
          'r',
          actions: {
            'forwardTo': [_address('z@z.it')],
          },
        ),
      ),
      ('that moves into Posta eliminata', _rule('r', actions: {'moveToFolder': 'f-deleteditems'})),
      ('that moves into the spam', _rule('r', actions: {'moveToFolder': 'f-junkemail'})),
    ]) {
      test('$name: shown, never editable', () async {
        final read = await _Outlook([rule]).read();
        expect(read.editable, isFalse);
        expect(read.enabled, name != 'turned off');
        expect(read.conditions, isNotEmpty);
        expect(read.actions, isNotEmpty);
      });
    }

    test('a rule for every message says so', () async {
      final rule = await _Outlook([_rule('r', conditions: {})]).read();
      expect(rule.conditions, const [RuleTrait(RuleTraitKind.everyMessage)]);
    });
  });

  test('the list is in the order Outlook applies it', () async {
    final outlook = _Outlook([_rule('b', sequence: 2), _rule('a')]);
    expect((await outlook.backend.list() as Ok<List<MailRule>>).value.map((r) => r.id), ['a', 'b']);
  });

  test('without the permission even the list is refused, and so is a write', () async {
    final outlook = _Outlook([])..allowed = false;
    expect((await outlook.backend.list() as Err).failure, isA<RulesScopeFailure>());
    expect(
      (await outlook.backend.create(RuleContent(from: 'a@b.it', star: true)) as Err).failure,
      isA<RulesScopeFailure>(),
    );
    expect(outlook.writes, isEmpty);
  });

  test('a new one goes last, and its domain never takes a longer one', () async {
    final outlook = _Outlook([_rule('a', sequence: 7)]);
    await outlook.backend.create(outlook.backend.kept(RuleContent(from: 'Acme.com', markRead: true)));
    final (_, _, body) = outlook.writes.single;
    expect((body['sequence'], body['displayName']), (8, 'Postino: @acme.com'));
    expect(body['conditions'], {
      'senderContains': ['@acme.com'],
    });
  });

  test('the Stella is a category, among those of the user first', () async {
    final outlook = _Outlook([]);
    await outlook.backend.create(RuleContent(from: 'a@b.it', star: true));
    expect(outlook.writes.map((w) => w.$2), ['outlook/masterCategories', 'mailFolders/inbox/messageRules']);
    expect(outlook.writes.last.$3['actions'], {
      'assignCategories': ['Postino: Stella'],
    });
  });

  test('Archivia makes the folder when the mailbox has none', () async {
    final outlook = _Outlook([], hasArchive: false);
    final created = (await outlook.backend.create(RuleContent(from: 'a@b.it', archive: true)) as Ok<MailRule>).value;
    expect(created.content.archive, isTrue);
    expect(outlook.rules.single['actions'], {'moveToFolder': 'f-new-archive'});
  });

  test('an edit keeps the place, «stop» and a name given by the user, and clears what it no longer says', () async {
    final outlook = _Outlook([
      _rule('r', sequence: 3, actions: {'markAsRead': true, 'stopProcessingRules': true}),
    ]);
    final changed = await outlook.backend.update('r', RuleContent(subject: 'fattura', delete: true));
    expect(
      (changed as Ok<MailRule>).value,
      MailRule.of('r', RuleContent(subject: 'fattura', delete: true), stops: true),
    );
    final (method, _, body) = outlook.writes.single;
    expect(method, 'PATCH');
    expect(body.keys, ['conditions', 'actions']);
    expect((body['conditions']! as Map)['fromAddresses'], isNull);
    expect((body['conditions']! as Map).containsKey('fromAddresses'), isTrue);
    expect((body['actions']! as Map)['markAsRead'], isNull);
    expect(outlook.rules.single['sequence'], 3);
  });

  test('one that became something Postino cannot express, or is gone, is not written over', () async {
    final outlook = _Outlook([
      _rule('r', more: {'isEnabled': false}),
    ]);
    for (final id in ['r', 'gone']) {
      final failed = await outlook.backend.update(id, RuleContent(from: 'a@b.it', star: true)) as Err;
      expect(failed.failure, isA<NotFoundFailure>());
    }
    expect(outlook.writes, isEmpty);
  });

  test('one like it already there is not made twice', () async {
    final outlook = _Outlook([
      _rule(
        'r',
        conditions: {
          'senderContains': ['@acme.com'],
        },
      ),
    ]);
    final made = await outlook.backend.create(RuleContent(from: '@acme.com', markRead: true)) as Ok<MailRule>;
    expect(made.value.id, 'r');
    expect(outlook.writes, isEmpty);
  });

  test('one that became something Postino cannot express is not deleted', () async {
    final outlook = _Outlook([
      _rule(
        'r',
        more: {
          'exceptions': {
            'subjectContains': ['a'],
          },
        },
      ),
      _rule('mine'),
    ]);
    expect((await outlook.backend.delete('r') as Err).failure, isA<NotFoundFailure>());
    expect(await outlook.backend.delete('mine'), isA<Ok<void>>());
    expect(outlook.rules.map((r) => r['id']), ['r']);
  });

  test('one already gone counts as deleted', () async {
    expect(await _Outlook([]).backend.delete('gone'), isA<Ok<void>>());
  });

  group('the mail already there', () {
    final outlook = _Outlook(
      [],
      inbox: [
        _message('m1', attached: true),
        _message('m2', from: 'bob@notacme.com'),
        _message('m3', to: 'other@y.it', cc: 'me@x.it'),
      ],
    );
    Future<List<String>> matching(RuleContent c) async => (await outlook.backend.matching(c) as Ok<List<String>>).value;

    test('is found by sender, recipients in Cc too, subject and attachment', () async {
      expect(await matching(RuleContent(from: 'acme.com')), ['m1', 'm3']);
      expect(await matching(RuleContent(to: 'ME@x.it')), ['m1', 'm2', 'm3']);
      expect(await matching(RuleContent(to: '@y.it')), ['m3']);
      expect(await matching(RuleContent(subject: 'fattura', hasAttachment: true)), ['m1']);
      expect(await matching(RuleContent(subject: 'altro')), isEmpty);
    });

    test('gets the flag at once, without the category, then moves; one no longer found stays', () async {
      outlook.writes.clear();
      final content = RuleContent(from: '@acme.com', labelId: 'f-viaggi', star: true, markRead: true);
      expect(await outlook.backend.apply(content, ['m1', 'm2']), isA<Ok<void>>());
      expect(outlook.writes.map((w) => (w.$1, w.$2)), [('PATCH', 'messages/m1'), ('POST', 'messages/m1/move')]);
      expect(outlook.writes.first.$3, {
        'flag': {'flagStatus': 'flagged'},
        'isRead': true,
      });
      expect(outlook.writes.last.$3, {'destinationId': 'f-viaggi'});
    });
  });
}
