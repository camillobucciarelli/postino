// The Regole of a Gmail Account over a MockClient (#444): the calls to the filters and to the mail already there.
import 'dart:async';
import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:postino/core/data/gmail/gmail_rules.dart';
import 'package:postino/core/data/gmail/google_client.dart';
import 'package:postino/core/data/oauth/oauth_tokens.dart';
import 'package:postino/core/domain/result.dart';
import 'package:postino/core/domain/rules/mail_rule.dart';
import 'package:postino/core/domain/rules/rule_content.dart';

import '../../../support/fake_platform.dart';

const _account = 'gmail:ada@gmail.com';
final _now = DateTime.utc(2026, 11, 5, 12);
final _content = RuleContent(from: 'a@b.it', labelId: 'Label_1', archive: true);

({GmailRules rules, List<http.Request> requests}) _rules(FutureOr<http.Response> Function(http.Request) handler) {
  final keychain = FakeSecureStore();
  unawaited(
    OAuthTokens(
      access: 'ya29.a',
      refresh: '1//r',
      expiresAt: _now.add(const Duration(hours: 1)),
    ).write(keychain, _account),
  );
  final requests = <http.Request>[];
  return (
    rules: GmailRules(
      _account,
      keychain,
      MockClient((r) async {
        requests.add(r);
        return handler(r);
      }),
      FakeClock(_now),
      client: const GoogleClient('test'),
      sleep: (_) async {},
    ),
    requests: requests,
  );
}

http.Response _json(Object body, [int status = 200]) => http.Response(jsonEncode(body), status);

final _noScope = _json({
  'error': {
    'code': 403,
    'status': 'PERMISSION_DENIED',
    'details': [
      {'reason': 'ACCESS_TOKEN_SCOPE_INSUFFICIENT'},
    ],
  },
}, 403);

Matcher _failure<F>() => isA<Err<Object?>>().having((e) => e.failure, 'failure', isA<F>());

void main() {
  test('lists the filters; an Account with none has an empty answer', () async {
    final t = _rules(
      (_) => _json({
        'filter': [
          {
            'id': 'f1',
            'criteria': {'from': 'a@b.it'},
            'action': {
              'addLabelIds': ['Label_1'],
              'removeLabelIds': ['INBOX'],
            },
          },
        ],
      }),
    );
    expect((await t.rules.list() as Ok<List<MailRule>>).value, [MailRule.of('f1', _content)]);
    expect(t.requests.single.url.path, '/gmail/v1/users/me/settings/filters');
    expect((await _rules((_) => _json({})).rules.list() as Ok<List<MailRule>>).value, isEmpty);
  });

  test('creates a filter', () async {
    final t = _rules((_) => _json({'id': 'f2'}));
    expect((await t.rules.create(_content) as Ok<MailRule>).value, MailRule.of('f2', _content));
    expect(t.requests.single.method, 'POST');
    expect(jsonDecode(t.requests.single.body), {
      'criteria': {'from': 'a@b.it'},
      'action': {
        'addLabelIds': ['Label_1'],
        'removeLabelIds': ['INBOX'],
      },
    });
  });

  test('without the permission a write says so, and is no failure of the Account', () async {
    final t = _rules((_) => _noScope);
    expect(await t.rules.create(_content), _failure<RulesScopeFailure>());
    expect(await t.rules.delete('f1'), _failure<RulesScopeFailure>());
  });

  test('deletes a filter; one already gone is deleted', () async {
    final t = _rules((_) => http.Response('', 204));
    expect(await t.rules.delete('f1'), isA<Ok<void>>());
    expect((t.requests.single.method, t.requests.single.url.pathSegments.last), ('DELETE', 'f1'));
    expect(await _rules((_) => _json({}, 404)).rules.delete('f1'), isA<Ok<void>>());
  });

  test('finds every page of the matching mail, in the inbox only', () async {
    final t = _rules(
      (r) => r.url.queryParameters['pageToken'] == null
          ? _json({
              'messages': [
                {'id': 'm1'},
              ],
              'nextPageToken': 'p2',
            })
          : _json({
              'messages': [
                {'id': 'm2'},
              ],
            }),
    );
    expect((await t.rules.matching(_content) as Ok<List<String>>).value, ['m1', 'm2']);
    expect({for (final r in t.requests) r.url.queryParameters['labelIds']}, {'INBOX'});
    expect(t.requests.first.url.queryParameters['q'], 'from:a@b.it');
  });

  test('applies only to the confirmed messages still in the inbox, a thousand at a time', () async {
    final here = [for (var i = 1; i <= 1500; i++) 'm$i', 'arrived-later'];
    final t = _rules(
      (r) => r.method == 'GET'
          ? _json({
              'messages': [
                for (final id in here) {'id': id},
              ],
            })
          : http.Response('', 204),
    );
    final confirmed = ['archived-meanwhile', for (var i = 1; i <= 1500; i++) 'm$i'];
    expect(await t.rules.apply(_content, confirmed), isA<Ok<void>>());
    final bodies = [
      for (final r in t.requests)
        if (r.method == 'POST') jsonDecode(r.body) as Map<String, dynamic>,
    ];
    expect([for (final b in bodies) (b['ids'] as List<dynamic>).length], [1000, 500]);
    expect([for (final b in bodies) ...b['ids'] as List<dynamic>], confirmed.skip(1));
    expect(bodies.first['addLabelIds'], ['Label_1']);
    expect(bodies.first['removeLabelIds'], ['INBOX']);
  });
}
