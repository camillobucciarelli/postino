// The OAuth tokens of a Google Account on their own, over a MockClient standing for the token endpoint.
import 'dart:async';
import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:postino/core/data/oauth/oauth_auth.dart';
import 'package:postino/core/data/oauth/oauth_failed.dart';
import 'package:postino/core/data/oauth/oauth_tokens.dart';
import 'package:postino/core/domain/platform_services.dart';
import 'package:postino/core/domain/result.dart';

import '../../../support/fake_platform.dart';
import '../../../support/gmail_recorded.dart';

/// A OAuthAuth on [keychain], the token endpoint answering the recorded `token_refresh` or [token].
({OAuthAuth auth, List<http.Request> requests}) _auth(
  FakeSecureStore keychain, {
  String token = 'token_refresh',
  FakeClock? clock,
}) {
  final requests = <http.Request>[];
  final auth = OAuthAuth(
    gmailAccount,
    keychain,
    MockClient((r) async {
      requests.add(r);
      return gmailFixture(token);
    }),
    clock ?? FakeClock(gmailNow),
    client: gmailTestClient,
  );
  return (auth: auth, requests: requests);
}

Matcher _throwsFailure<F>() => throwsA(isA<OAuthFailed>().having((e) => e.failure, 'failure', isA<F>()));

void main() {
  test('refresh swaps the access token in the keychain, keeping the refresh token', () async {
    final keychain = gmailKeychain();
    final t = _auth(keychain);
    await t.auth.refresh(await t.auth.tokens());

    final r = t.requests.single;
    expect(r.url, Uri.parse('https://oauth2.googleapis.com/token'));
    expect(r.bodyFields, {
      'grant_type': 'refresh_token',
      'refresh_token': '1//refresh',
      'client_id': 'test-client.apps.googleusercontent.com',
    });
    final saved = (await OAuthTokens.read(keychain, gmailAccount))!;
    expect((saved.access, saved.refresh), ('ya29.refreshed', '1//refresh'));
    expect(saved.expiresAt, gmailNow.add(const Duration(seconds: 3599)));
  });

  test('a refresh that ends after the Account was removed does not write its tokens back (#174)', () async {
    final keychain = gmailKeychain();
    final t = _auth(keychain);
    final old = await t.auth.tokens();
    await OAuthTokens.delete(keychain, gmailAccount);

    await t.auth.refresh(old);

    expect(keychain.values, isEmpty);
  });

  test('a refresh that ends after the Account was connected again keeps the new tokens (#174)', () async {
    final keychain = gmailKeychain();
    final t = _auth(keychain);
    final old = await t.auth.tokens();
    await OAuthTokens(access: 'new', refresh: '1//new', expiresAt: gmailNow).write(keychain, gmailAccount);

    await t.auth.refresh(old);

    expect((await OAuthTokens.read(keychain, gmailAccount))!.refresh, '1//new');
  });

  test('validTokens keeps a valid access token and refreshes an expired one', () async {
    final valid = _auth(gmailKeychain());
    expect((await valid.auth.validTokens()).access, 'ya29.initial');
    expect(valid.requests, isEmpty);

    final expired = _auth(gmailKeychain(validFor: Duration.zero));
    expect((await expired.auth.validTokens()).access, 'ya29.refreshed');
    expect(expired.requests.single.url.path, '/token');
  });

  test('no tokens in the keychain, or a revoked refresh token, is an AuthFailure', () async {
    final none = _auth(FakeSecureStore());
    await expectLater(
      none.auth.validTokens(),
      throwsA(
        isA<OAuthFailed>().having((e) => '${e.failure}', 'failure', 'AuthFailure(token refresh: no tokens here)'),
      ),
    );
    expect(none.requests, isEmpty);

    final revoked = _auth(gmailKeychain(validFor: Duration.zero), token: 'token_invalid_grant');
    await expectLater(revoked.auth.validTokens(), _throwsFailure<AuthFailure>());
  });

  test('invalid_grant says why in the AuthFailure: Provider, status and error, never the description (#353)', () async {
    final refused = _auth(gmailKeychain(validFor: Duration.zero), token: 'token_invalid_grant');
    await expectLater(
      refused.auth.validTokens(),
      throwsA(
        isA<OAuthFailed>().having(
          (e) => '${e.failure}',
          'failure',
          'AuthFailure(token refresh: oauth2.googleapis.com, HTTP 400, invalid_grant)',
        ),
      ),
    );
  });

  test('a token adopted from the synced file is said so when it is refused (#353)', () async {
    final keychain = FakeSecureStore();
    await OAuthTokens(
      access: '',
      refresh: '1//from-file',
      expiresAt: DateTime.utc(1970),
      synced: true,
    ).write(keychain, gmailAccount);
    // A refresh that works keeps knowing where the refresh token came from.
    await _auth(keychain).auth.validTokens();
    expect((await OAuthTokens.read(keychain, gmailAccount))!.synced, isTrue);
    await OAuthTokens(
      access: '',
      refresh: '1//from-file',
      expiresAt: DateTime.utc(1970),
      synced: true,
    ).write(keychain, gmailAccount);
    final refused = _auth(keychain, token: 'token_invalid_grant');
    await expectLater(
      refused.auth.validTokens(),
      throwsA(isA<OAuthFailed>().having((e) => '${e.failure}', 'failure', endsWith('invalid_grant, synced token)'))),
    );
  });

  test('the client refused, not the token: an UnexpectedFailure, the Account stays connected (#353)', () async {
    for (final (status, error) in [(401, 'invalid_client'), (401, 'unauthorized_client'), (400, 'invalid_request')]) {
      final auth = OAuthAuth(
        gmailAccount,
        gmailKeychain(validFor: Duration.zero),
        MockClient((_) async => gmailJson({'error': error, 'error_description': 'Unauthorized'}, status)),
        FakeClock(gmailNow),
        client: gmailTestClient,
      );
      await expectLater(
        auth.validTokens(),
        throwsA(
          isA<OAuthFailed>().having(
            (e) => '${e.failure}',
            'failure',
            'UnexpectedFailure(token refresh: oauth2.googleapis.com, HTTP $status, $error)',
          ),
        ),
      );
    }
  });

  test('an error code longer than an OAuth one is cut in the log (#353)', () async {
    final long = 'x' * 50;
    final auth = OAuthAuth(
      gmailAccount,
      gmailKeychain(validFor: Duration.zero),
      MockClient((_) async => gmailJson({'error': long}, 400)),
      FakeClock(gmailNow),
      client: gmailTestClient,
    );
    await expectLater(
      auth.validTokens(),
      throwsA(isA<OAuthFailed>().having((e) => '${e.failure}', 'failure', endsWith('HTTP 400, ${'x' * 40})'))),
    );
  });

  test('a refused refresh tries once the refresh token another device brought meanwhile (#321)', () async {
    final keychain = gmailKeychain(validFor: Duration.zero);
    final requests = <String>[];
    final auth = OAuthAuth(
      gmailAccount,
      keychain,
      MockClient((r) async {
        requests.add(r.bodyFields['refresh_token']!);
        // The voce from another device arrives while this refresh is in flight.
        if (requests.length == 1) {
          await OAuthTokens(access: 'a', refresh: '1//arrived', expiresAt: gmailNow).write(keychain, gmailAccount);
          return gmailFixture('token_invalid_grant');
        }
        return gmailFixture('token_refresh');
      }),
      FakeClock(gmailNow),
      client: gmailTestClient,
    );

    expect((await auth.validTokens()).access, 'ya29.refreshed');
    expect(requests, ['1//refresh', '1//arrived']);
    expect((await auth.tokens())!.refresh, '1//arrived');
  });

  test('a refresh token refused with nothing else in the keychain, or refused again, is an AuthFailure', () async {
    final same = _auth(gmailKeychain(validFor: Duration.zero), token: 'token_invalid_grant');
    await expectLater(same.auth.validTokens(), _throwsFailure<AuthFailure>());
    expect(same.requests, hasLength(1));

    // The one tried again is refused too: no further round.
    final keychain = gmailKeychain(validFor: Duration.zero);
    var n = 0;
    final auth = OAuthAuth(
      gmailAccount,
      keychain,
      MockClient((r) async {
        await OAuthTokens(access: 'a', refresh: '1//other-${n++}', expiresAt: gmailNow).write(keychain, gmailAccount);
        return gmailFixture('token_invalid_grant');
      }),
      FakeClock(gmailNow),
      client: gmailTestClient,
    );
    await expectLater(auth.validTokens(), _throwsFailure<AuthFailure>());
    expect(n, 2);
  });

  test('a keychain that fails the read again after a refused refresh still answers AuthFailure (#321)', () async {
    final keychain = gmailKeychain(validFor: Duration.zero);
    final auth = OAuthAuth(
      gmailAccount,
      keychain,
      MockClient((r) async {
        keychain.failure = Exception('locked');
        return gmailFixture('token_invalid_grant');
      }),
      FakeClock(gmailNow),
      client: gmailTestClient,
    );
    await expectLater(auth.validTokens(), _throwsFailure<AuthFailure>());
  });

  test('the scopes of a token saved without them are learnt at its refresh, then kept (#321)', () async {
    final keychain = gmailKeychain(validFor: Duration.zero);
    final t = _auth(keychain);
    await t.auth.validTokens();
    expect((await t.auth.tokens())!.scopes, ['https://mail.google.com/']);

    const consented = ['https://mail.google.com/', 'openid', 'https://www.googleapis.com/auth/drive.appdata'];
    await OAuthTokens(
      access: 'a',
      refresh: '1//refresh',
      expiresAt: gmailNow,
      scopes: consented,
    ).write(keychain, gmailAccount);
    await t.auth.validTokens();
    expect((await t.auth.tokens())!.scopes, consented);
  });

  test('authorized sends again with a refreshed token after a 401, once', () async {
    final t = _auth(gmailKeychain());
    final sent = <String>[];
    final r = await t.auth.authorized((access) async {
      sent.add(access);
      return http.Response(jsonEncode({}), 401);
    });
    expect(r.statusCode, 401);
    expect(sent, ['ya29.initial', 'ya29.refreshed']);
  });

  Future<http.Response> ok(String access) async => http.Response('{}', 200);

  test('requests with a valid token read the keychain once, in parallel too (#395)', () async {
    final keychain = gmailKeychain();
    final t = _auth(keychain);
    await Future.wait([for (var i = 0; i < 5; i++) t.auth.authorized(ok)]);
    for (var i = 0; i < 5; i++) {
      await t.auth.authorized(ok);
    }
    expect(keychain.reads, 1);
    expect(t.requests, isEmpty);
  });

  test('an expired token is read again and refreshed once for requests in parallel (#395)', () async {
    final keychain = gmailKeychain();
    final clock = FakeClock(gmailNow);
    final t = _auth(keychain, clock: clock);
    await t.auth.authorized(ok);
    clock.current = gmailNow.add(const Duration(hours: 1));

    final sent = <String>[];
    await Future.wait([
      for (var i = 0; i < 5; i++)
        t.auth.authorized((access) async {
          sent.add(access);
          return http.Response('{}', 200);
        }),
    ]);

    expect(sent, List.filled(5, 'ya29.refreshed'));
    expect(t.requests, hasLength(1));
    // The read of the expired token, and the one before writing the refreshed one back.
    expect(keychain.reads, 3);
  });

  test('after a 401 the refreshed token is kept for the next requests (#395)', () async {
    final keychain = gmailKeychain();
    final t = _auth(keychain);
    final sent = <String>[];
    await t.auth.authorized((access) async {
      sent.add(access);
      return http.Response('{}', access == 'ya29.initial' ? 401 : 200);
    });
    final reads = keychain.reads;
    await t.auth.authorized((access) async {
      sent.add(access);
      return http.Response('{}', 200);
    });

    expect(sent, ['ya29.initial', 'ya29.refreshed', 'ya29.refreshed']);
    expect(reads, greaterThan(1));
    expect(keychain.reads, reads);
  });

  test('forget: the next request reads the keychain, where a consent saved more scopes (#395)', () async {
    final keychain = gmailKeychain();
    final t = _auth(keychain);
    await t.auth.validTokens();
    await OAuthTokens(
      access: 'ya29.drive',
      refresh: '1//refresh',
      expiresAt: gmailNow.add(const Duration(hours: 1)),
    ).write(keychain, gmailAccount);

    t.auth.forget();
    expect((await t.auth.validTokens()).access, 'ya29.drive');
  });

  test('requests refused with 401 in parallel refresh the token once (#395)', () async {
    final t = _auth(gmailKeychain());
    final refused = [Completer<void>(), Completer<void>()];
    final sent = <String>[];
    final requests = [
      for (final r in refused)
        t.auth.authorized((access) async {
          sent.add(access);
          if (access != 'ya29.initial') return http.Response('{}', 200);
          await r.future;
          return http.Response('{}', 401);
        }),
    ];
    await Future<void>.delayed(Duration.zero);
    refused[0].complete();
    await requests[0];
    refused[1].complete();
    await requests[1];

    expect(sent, ['ya29.initial', 'ya29.initial', 'ya29.refreshed', 'ya29.refreshed']);
    expect(t.requests, hasLength(1));
  });

  test('a refresh for expiry and one after a 401 at the same time are one refresh (#395)', () async {
    final clock = FakeClock(gmailNow);
    final endpoint = Completer<void>();
    var refreshes = 0;
    final auth = OAuthAuth(
      gmailAccount,
      gmailKeychain(),
      MockClient((r) async {
        refreshes++;
        await endpoint.future;
        return gmailFixture('token_refresh');
      }),
      clock,
      client: gmailTestClient,
    );
    final refused = Completer<void>();
    final a = auth.authorized((access) async {
      if (access != 'ya29.initial') return http.Response('{}', 200);
      await refused.future;
      return http.Response('{}', 401);
    });
    await Future<void>.delayed(Duration.zero);
    // The token expires while A waits: B refreshes it, and A's 401 comes during that refresh.
    clock.current = gmailNow.add(const Duration(hours: 1));
    final b = auth.validTokens();
    await Future<void>.delayed(Duration.zero);
    refused.complete();
    await Future<void>.delayed(Duration.zero);
    endpoint.complete();
    await Future.wait([a, b]);

    expect(refreshes, 1);
  });

  test('a 401 refreshes even while a read of the keychain is in progress, never resending that token', () async {
    final keychain = gmailKeychain();
    final t = _auth(keychain);
    final refused = Completer<void>();
    final sent = <String>[];
    final a = t.auth.authorized((access) async {
      sent.add(access);
      if (access != 'ya29.initial') return http.Response('{}', 200);
      await refused.future;
      return http.Response('{}', 401);
    });
    await Future<void>.delayed(Duration.zero);
    // Another request reads the keychain, slowly, while A's 401 comes.
    final gate = Completer<void>();
    keychain.readGate = gate.future;
    t.auth.forget();
    final b = t.auth.validTokens();
    refused.complete();
    await Future<void>.delayed(Duration.zero);
    keychain.readGate = null;
    gate.complete();
    await Future.wait([a, b]);

    expect(sent.last, 'ya29.refreshed');
    expect(t.requests, hasLength(1));
  });

  test('a read of the keychain that ends after a refresh does not keep the refused token (#395)', () async {
    final keychain = _SlowKeychain()..values.addAll(gmailKeychain().values);
    final t = _auth(keychain);
    final refused = Completer<void>();
    final sent = <String>[];
    Future<http.Response> send(String access) async {
      sent.add(access);
      if (access != 'ya29.initial') return http.Response('{}', 200);
      await refused.future;
      return http.Response('{}', 401);
    }

    final a = t.auth.authorized(send);
    await Future<void>.delayed(Duration.zero);
    // Another request starts reading the keychain, which still holds the token about to be refused.
    final gate = Completer<void>();
    keychain.readGate = gate.future;
    t.auth.forget();
    final b = t.auth.validTokens();
    await Future<void>.delayed(Duration.zero);
    keychain.readGate = null;
    refused.complete();
    await a;
    // The read ends only now, after the refresh, with the old token.
    gate.complete();
    await b;
    await t.auth.authorized(send);

    expect(sent, ['ya29.initial', 'ya29.refreshed', 'ya29.refreshed']);
    expect(t.requests, hasLength(1));
  });

  test('a read of the keychain that ends after a refresh still returns a token a consent saved later (#395)', () async {
    final keychain = gmailKeychain();
    final clock = FakeClock(gmailNow);
    final t = _auth(keychain, clock: clock);
    final old = await t.auth.tokens();
    // A request reads the keychain, slowly, after a 403 for a missing scope.
    final gate = Completer<void>();
    keychain.readGate = gate.future;
    t.auth.forget();
    final b = t.auth.validTokens();
    keychain.readGate = null;
    await t.auth.refresh(old);
    // The consent saves its token afterwards, and the read ends with it.
    clock.current = gmailNow.add(const Duration(minutes: 1));
    await OAuthTokens(
      access: 'ya29.consented',
      refresh: '1//consented',
      expiresAt: clock.current.add(const Duration(hours: 1)),
    ).write(keychain, gmailAccount);
    gate.complete();

    expect((await b).access, 'ya29.consented');
  });

  test('forget() during a read of the keychain: the next request uses the token a consent saved (#415)', () async {
    final keychain = _SlowKeychain()..values.addAll(gmailKeychain().values);
    final t = _auth(keychain);
    // A read starts with the token about to be refused for a missing scope.
    final gate = Completer<void>();
    keychain.readGate = gate.future;
    final b = t.auth.validTokens();
    keychain.readGate = null;
    t.auth.forget();
    await OAuthTokens(
      access: 'ya29.consented',
      refresh: '1//consented',
      expiresAt: gmailNow.add(const Duration(hours: 1)),
    ).write(keychain, gmailAccount);
    // The next request reads the keychain again, without waiting for the stalled read.
    expect((await t.auth.validTokens().timeout(const Duration(seconds: 1))).access, 'ya29.consented');
    gate.complete();
    await b;

    expect((await t.auth.validTokens()).access, 'ya29.consented');
  });

  test('a read that ends while a refresh waits for the token endpoint gets the refreshed token (#415)', () async {
    final endpoint = Completer<void>();
    final auth = OAuthAuth(
      gmailAccount,
      gmailKeychain(),
      MockClient((r) async {
        await endpoint.future;
        return gmailFixture('token_refresh');
      }),
      FakeClock(gmailNow),
      client: gmailTestClient,
    );
    final a = auth.refresh(await auth.tokens());
    final b = auth.validTokens();
    await Future<void>.delayed(Duration.zero);
    endpoint.complete();

    expect((await b).access, 'ya29.refreshed');
    await a;
  });

  test('a read during a refresh of the old grant returns the token a consent saved meanwhile (#415)', () async {
    final keychain = gmailKeychain();
    final endpoint = Completer<void>();
    final auth = OAuthAuth(
      gmailAccount,
      keychain,
      MockClient((r) async {
        await endpoint.future;
        return gmailFixture('token_refresh');
      }),
      FakeClock(gmailNow),
      client: gmailTestClient,
    );
    final a = auth.refresh(await auth.tokens());
    await OAuthTokens(
      access: 'ya29.consented',
      refresh: '1//consented',
      expiresAt: gmailNow.add(const Duration(hours: 1)),
    ).write(keychain, gmailAccount);
    final b = auth.validTokens();
    await Future<void>.delayed(Duration.zero);
    endpoint.complete();

    expect((await b).access, 'ya29.consented');
    await a;
  });

  test('a read started during a refresh and ended after it gets the refreshed token (#415)', () async {
    final keychain = _SlowKeychain()..values.addAll(gmailKeychain().values);
    final endpoint = Completer<void>();
    final auth = OAuthAuth(
      gmailAccount,
      keychain,
      MockClient((r) async {
        await endpoint.future;
        return gmailFixture('token_refresh');
      }),
      FakeClock(gmailNow),
      client: gmailTestClient,
    );
    final a = auth.refresh(await auth.tokens());
    final gate = Completer<void>();
    keychain.readGate = gate.future;
    final b = auth.validTokens();
    keychain.readGate = null;
    endpoint.complete();
    await a;
    gate.complete();

    expect((await b).access, 'ya29.refreshed');
  });

  test(
    'a refreshed token is not kept when the Account was removed meanwhile: the next one reads again (#395)',
    () async {
      final keychain = gmailKeychain(validFor: Duration.zero);
      final t = _auth(keychain);
      final old = await t.auth.tokens();
      await OAuthTokens.delete(keychain, gmailAccount);
      await t.auth.refresh(old);

      await expectLater(t.auth.validTokens(), _throwsFailure<AuthFailure>());
    },
  );

  test('a token endpoint that never answers is offline, not a refresh that hangs nor a stalled request', () async {
    final auth = OAuthAuth(
      gmailAccount,
      gmailKeychain(),
      MockClient((r) => Completer<http.Response>().future),
      FakeClock(gmailNow),
      client: gmailTestClient,
      refreshWithin: const Duration(milliseconds: 10),
    );
    await expectLater(
      auth.refresh(await auth.tokens()),
      throwsA(
        isA<OAuthFailed>().having(
          (e) => e.failure,
          'failure',
          isA<OfflineFailure>()
              .having((f) => f.stalled, 'stalled', false)
              .having((f) => f.detail, 'detail', 'token refresh: oauth2.googleapis.com, no answer'),
        ),
      ),
    );
  });

  test('a server error of the token endpoint is offline, its HTML page too: the Account stays connected', () async {
    final keychain = gmailKeychain();
    final auth = OAuthAuth(
      gmailAccount,
      keychain,
      MockClient((r) async => http.Response('<html>Bad Gateway</html>', 502)),
      FakeClock(gmailNow),
      client: gmailTestClient,
    );
    await expectLater(
      auth.refresh(await auth.tokens()),
      throwsA(
        isA<OAuthFailed>().having(
          (e) => '${e.failure}',
          'failure',
          'OfflineFailure(token refresh: oauth2.googleapis.com, HTTP 502, no error)',
        ),
      ),
    );
    expect((await OAuthTokens.read(keychain, gmailAccount))!.refresh, '1//refresh');
  });

  test('a keychain that never answers is a failure that names it, not a sync that hangs', () async {
    final auth = OAuthAuth(
      gmailAccount,
      _SilentKeychain(),
      MockClient((r) async => gmailFixture('token_refresh')),
      FakeClock(gmailNow),
      client: gmailTestClient,
      keychainWithin: const Duration(milliseconds: 10),
    );
    await expectLater(
      auth.validTokens(),
      throwsA(
        isA<OAuthFailed>().having(
          (e) => e.failure,
          'failure',
          isA<OfflineFailure>()
              .having((f) => f.stalled, 'stalled', false)
              .having((f) => f.detail, 'detail', 'keychain did not answer'),
        ),
      ),
    );
  });
}

/// A keychain whose calls never complete: locked, or waiting behind a system prompt.
class _SilentKeychain() implements SecureStore {
  @override
  Future<String?> read(String key) => Completer<String?>().future;

  @override
  Future<void> write(String key, String value) => Completer<void>().future;

  @override
  Future<void> delete(String key) => Completer<void>().future;
}

/// A keychain whose read answers with the value it held when the read started, however long [readGate] holds it.
class _SlowKeychain() extends FakeSecureStore {
  @override
  Future<String?> read(String key) async {
    final value = values[key];
    reads++;
    await readGate;
    return value;
  }
}
