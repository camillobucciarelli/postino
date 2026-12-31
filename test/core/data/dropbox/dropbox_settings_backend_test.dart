// The file of the Impostazioni in Dropbox (#461, ADR 0026) over a fake file API: what goes on the wire, the revisions
// and every refusal.
import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:postino/core/data/dropbox/dropbox_client.dart';
import 'package:postino/core/data/dropbox/dropbox_http.dart';
import 'package:postino/core/data/dropbox/dropbox_settings_backend.dart';
import 'package:postino/core/data/oauth/oauth_tokens.dart';
import 'package:postino/core/domain/result.dart';

import '../../../support/fake_dropbox.dart';
import '../../../support/fake_platform.dart';

const _space = 'dropbox:ada@dropbox.example';
final _now = DateTime.utc(2026, 12, 31, 12);

void main() {
  late FakeDropbox dropbox;
  late FakeSecureStore keychain;

  Future<DropboxSettingsBackend> backend({http.Client? client, Duration validFor = const Duration(hours: 1)}) async {
    keychain = FakeSecureStore();
    await OAuthTokens(access: 'sl.a', refresh: 'refresh', expiresAt: _now.add(validFor)).write(keychain, _space);
    return DropboxSettingsBackend(
      DropboxHttp(_space, keychain, client ?? dropbox.client, FakeClock(_now), client: const DropboxClient('appkey')),
    );
  }

  Future<List<String>> read(DropboxSettingsBackend b) async => (await b.read() as Ok<List<String>>).value;
  Future<Failure> refused(Future<Result<Object?>> call) async => (await call as Err).failure;

  setUp(() => dropbox = FakeDropbox());

  test('no file yet: none read, and the first write only creates it', () async {
    final b = await backend();
    expect(await read(b), isEmpty);
    expect(await b.write('è uno'), isA<Ok<void>>());
    expect(dropbox.file, 'è uno');
    expect(dropbox.uploads.single, {
      'path': '/postino-settings.json',
      'mode': 'add',
      'autorename': false,
      'strict_conflict': true,
      'mute': true,
    });
    final upload = dropbox.requests.last;
    expect(upload.method, 'POST');
    expect('${upload.url}', 'https://content.dropboxapi.com/2/files/upload');
    expect(upload.headers['content-type'], 'application/octet-stream');
    expect(upload.headers['authorization'], 'Bearer sl.a');
    expect(await read(b), ['è uno']);
  });

  test('a write names the revision read, the next one that of the write before', () async {
    dropbox.put('one');
    final b = await backend();
    await b.read();
    final first = dropbox.rev;
    await b.write('two');
    final second = dropbox.rev;
    await b.write('three');
    expect(dropbox.file, 'three');
    expect(
      [for (final u in dropbox.uploads) u['mode']],
      [
        {'.tag': 'update', 'update': first},
        {'.tag': 'update', 'update': second},
      ],
    );
  });

  test('a file changed, created or deleted since the read is never written over', () async {
    final b = await backend();
    await b.read();
    dropbox.put('created meanwhile');
    expect(await refused(b.write('mine')), isA<SettingsConflictFailure>());
    await b.read();
    dropbox.put('changed meanwhile');
    expect(await refused(b.write('mine')), isA<SettingsConflictFailure>());
    expect(dropbox.file, 'changed meanwhile');
    await b.read();
    dropbox.put(null);
    expect(await refused(b.write('mine')), isA<SettingsConflictFailure>());
    expect(dropbox.file, isNull);
    // Read again as missing: now it is created anew.
    expect(await read(b), isEmpty);
    expect(await b.write('mine'), isA<Ok<void>>());
  });

  test('a file overwritten with something that is no text still opens, as a damaged one', () async {
    final b = await backend(
      client: MockClient(
        (_) async => http.Response.bytes([0xff, 0xfe, 0x00], 200, headers: {'dropbox-api-result': '{"rev":"1"}'}),
      ),
    );
    expect(await read(b), hasLength(1));
  });

  test('a write before any read never replaces a file', () async {
    dropbox.put('there');
    expect(await refused((await backend()).write('mine')), isA<SettingsConflictFailure>());
    expect(dropbox.file, 'there');
  });

  test('an expired token is refreshed without a secret, and the refresh token stays', () async {
    dropbox.put('x');
    final sent = <http.Request>[];
    final b = await backend(
      validFor: Duration.zero,
      client: MockClient((r) async {
        sent.add(r);
        if (r.url.path != '/oauth2/token') return dropbox.client.post(r.url, headers: r.headers, body: r.bodyBytes);
        return http.Response(jsonEncode({'access_token': 'sl.b', 'expires_in': 14400, 'token_type': 'bearer'}), 200);
      }),
    );
    expect(await read(b), ['x']);
    expect('${sent.first.url}', 'https://api.dropboxapi.com/oauth2/token');
    expect(sent.first.bodyFields, {'grant_type': 'refresh_token', 'refresh_token': 'refresh', 'client_id': 'appkey'});
    final saved = (await OAuthTokens.read(keychain, _space))!;
    expect((saved.access, saved.refresh), ('sl.b', 'refresh'));
  });

  test('access taken away in Dropbox: an AuthFailure, whatever the file API or the refresh says', () async {
    final revoked = await backend(
      client: MockClient(
        (r) async => r.url.path == '/oauth2/token'
            ? http.Response('{"error":"invalid_grant","error_description":"refresh token is invalid or revoked"}', 400)
            : FakeDropbox.refusal({'.tag': 'invalid_access_token'}, 401),
      ),
    );
    expect(await refused(revoked.read()), isA<AuthFailure>());

    var refreshed = 0;
    final scopeless = await backend(
      client: MockClient(
        (r) async => r.url.path == '/oauth2/token'
            ? http.Response(jsonEncode({'access_token': 'sl.${++refreshed}', 'expires_in': 14400}), 200)
            : FakeDropbox.refusal({'.tag': 'missing_scope', 'required_scope': 'files.content.read'}, 401),
      ),
    );
    expect('${await refused(scopeless.read())}', 'AuthFailure(Dropbox: HTTP 401 missing_scope)');
  });

  for (final (name, answer, failure) in [
    (
      'a full Dropbox',
      FakeDropbox.refusal({
        '.tag': 'path',
        'reason': {'.tag': 'insufficient_space'},
      }),
      isA<SpaceFullFailure>(),
    ),
    (
      'too many requests',
      FakeDropbox.refusal({
        'reason': {'.tag': 'too_many_requests'},
        'retry_after': 15,
      }, 429),
      isA<RateLimitFailure>(),
    ),
    (
      'too many writes',
      FakeDropbox.refusal({
        '.tag': 'path',
        'reason': {'.tag': 'too_many_write_operations'},
      }),
      isA<RateLimitFailure>(),
    ),
    ('Dropbox down', http.Response('<html>', 503), isA<OfflineFailure>()),
    ('a request it does not take', http.Response('Error in call', 400), isA<UnexpectedFailure>()),
  ]) {
    test('$name has a failure of its own', () async {
      dropbox.answer = answer;
      expect(await refused((await backend()).write('mine')), failure);
    });
  }

  test('no network is offline', () async {
    final b = await backend(client: MockClient((_) => throw http.ClientException('no route')));
    expect(await refused(b.read()), isA<OfflineFailure>());
  });

  test('a refusal says what in names of the API, never the token nor the content', () async {
    dropbox.answer = FakeDropbox.refusal({
      '.tag': 'path',
      'reason': {'.tag': 'disallowed_name'},
      'note': 'sl.a mine',
    });
    expect(
      '${await refused((await backend()).write('mine'))}',
      'UnexpectedFailure(Dropbox: HTTP 409 path disallowed_name)',
    );
  });
}
