// The Dropbox consent of a Spazio di sincronizzazione (#461, ADR 0026); the browser step is faked.
import 'dart:convert';

import 'package:crypto/crypto.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:postino/core/data/dropbox/dropbox_client.dart';
import 'package:postino/core/data/dropbox/dropbox_web_consent.dart';
import 'package:postino/core/domain/oauth_grant.dart';
import 'package:postino/core/domain/result.dart';

import '../../../support/fake_platform.dart';

final _now = DateTime.utc(2026, 12, 31, 12);

void main() {
  late List<http.Request> requests;
  late Uri opened;
  late String scheme;
  late http.Response account;

  DropboxWebConsent consent({String key = 'appkey', bool loopback = false, String Function(Uri url)? browser}) =>
      DropboxWebConsent(
        MockClient((r) async {
          requests.add(r);
          if (r.url.path != '/oauth2/token') return account;
          return http.Response(
            jsonEncode({
              'access_token': 'sl.granted',
              'refresh_token': 'refresh.granted',
              'expires_in': 14400,
              'token_type': 'bearer',
              'scope': 'account_info.read files.content.read files.content.write',
              'uid': '1',
              'account_id': 'dbid:x',
            }),
            200,
          );
        }),
        FakeClock(_now),
        FakeErrorLog(),
        client: DropboxClient(key),
        authenticate: ({required url, required callbackUrlScheme}) async {
          opened = Uri.parse(url);
          scheme = callbackUrlScheme;
          return browser?.call(opened) ??
              '${opened.queryParameters['redirect_uri']}?state=${opened.queryParameters['state']}&code=the.code';
        },
        loopback: loopback,
      );

  setUp(() {
    requests = [];
    account = http.Response(jsonEncode({'account_id': 'dbid:x', 'email': 'ada@dropbox.example'}), 200);
  });

  test('PKCE without a secret, only the file and the address, then the tokens and the address', () async {
    final grant = (await consent().run() as Ok<OAuthGrant>).value;
    expect(
      (grant.address, grant.accessToken, grant.refreshToken),
      ('ada@dropbox.example', 'sl.granted', 'refresh.granted'),
    );
    expect(grant.expiresAt, _now.add(const Duration(hours: 4)));

    expect('${opened.replace(query: '')}', 'https://www.dropbox.com/oauth2/authorize?');
    final q = opened.queryParameters;
    expect(q['client_id'], 'appkey');
    expect(q['response_type'], 'code');
    expect(q['token_access_type'], 'offline');
    expect(q['scope'], 'account_info.read files.content.read files.content.write');
    expect(q['redirect_uri'], 'db-appkey://2/token');
    expect(scheme, 'db-appkey');

    final [exchange, me] = requests;
    expect('${exchange.url}', 'https://api.dropboxapi.com/oauth2/token');
    final verifier = exchange.bodyFields['code_verifier']!;
    expect(exchange.bodyFields, {
      'grant_type': 'authorization_code',
      'code': 'the.code',
      'code_verifier': verifier,
      'redirect_uri': 'db-appkey://2/token',
      'client_id': 'appkey',
    });
    expect(q['code_challenge_method'], 'S256');
    expect(q['code_challenge'], base64Url.encode(sha256.convert(ascii.encode(verifier)).bytes).replaceAll('=', ''));
    expect((me.method, '${me.url}'), ('POST', 'https://api.dropboxapi.com/2/users/get_current_account'));
    expect(me.headers['authorization'], 'Bearer sl.granted');
    // Dropbox refuses a content type on a call without arguments.
    expect((me.headers['content-type'], me.body), (null, ''));
  });

  test('Dropbox always shows whose account it is, and signs it out only to pick another', () async {
    await consent().run();
    expect(opened.queryParameters['force_reapprove'], 'true');
    expect(opened.queryParameters, isNot(contains('force_reauthentication')));
    await consent().run(anotherAccount: true);
    expect(opened.queryParameters['force_reauthentication'], 'true');
  });

  test('Windows and Linux come back to localhost', () async {
    expect(await consent(loopback: true).run(), isA<Ok<OAuthGrant>>());
    expect(opened.queryParameters['redirect_uri'], 'http://localhost:53682');
    expect(scheme, 'http://localhost:53682');
  });

  test('without an App key it is not available, and no browser opens', () async {
    final none = consent(key: '', browser: (_) => fail('opened'));
    expect(none.available, isFalse);
    expect((await none.run() as Err).failure, isA<ConfigurationFailure>());
    expect(consent().available, isTrue);
  });

  test('the user backs out: on the page, or by closing it', () async {
    final denied = consent(
      browser: (u) => 'db-appkey://2/token?state=${u.queryParameters['state']}&error=access_denied',
    );
    expect((await denied.run() as Err).failure, isA<CancelledFailure>());
    final closed = consent(browser: (_) => throw PlatformException(code: 'CANCELED'));
    expect((await closed.run() as Err).failure, isA<CancelledFailure>());
    expect(requests, isEmpty);
  });

  test('without the address nothing is granted: no space could be named', () async {
    account = http.Response('{"error":{".tag":"too_many_requests"}}', 429);
    expect((await consent().run() as Err).failure, isA<RateLimitFailure>());
  });
}
