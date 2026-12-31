// The file of the Impostazioni in a bucket (#463, ADR 0026): what goes on the wire, the ETags and the refusals.
import 'dart:async';
import 'dart:io';

import 'package:fake_async/fake_async.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:postino/core/data/s3/s3_credentials.dart';
import 'package:postino/core/data/sync/settings_backend_factory.dart';
import 'package:postino/core/domain/result.dart';
import 'package:postino/core/domain/s3_access.dart';
import 'package:postino/core/domain/s3_bucket.dart';
import 'package:postino/core/domain/settings_backend.dart';

import '../../../support/fake_platform.dart';
import '../../../support/fake_s3.dart';

void main() {
  late FakeS3 s3;
  late FakeSecureStore keychain;
  final space = s3Access.bucket.space;

  Future<SettingsBackend> backend({http.Client? client, S3Access? access}) async {
    keychain = FakeSecureStore();
    await S3Credentials(access ?? s3Access).write(keychain, space.id);
    return newSettingsBackend(space, keychain, client ?? s3.client, FakeClock(DateTime.utc(2026, 12, 31, 12)));
  }

  Future<List<String>> read(SettingsBackend b) async => (await b.read() as Ok<List<String>>).value;
  Future<Failure> refused(Future<Result<Object?>> call) async => (await call as Err).failure;

  setUp(() => s3 = FakeS3());

  test('no file yet: none read, and the first write only creates it', () async {
    final b = await backend();
    expect(await read(b), isEmpty);
    expect(await b.write('è uno'), isA<Ok<void>>());
    expect(s3.file, 'è uno');
    final put = s3.requests.last;
    expect('${put.method} ${put.url}', 'PUT https://acme.r2.cloudflarestorage.com/postino/postino-settings.json');
    expect(put.headers['if-none-match'], '*');
    expect(put.headers['accept-encoding'], 'identity');
    expect(put.followRedirects, isFalse);
    expect(put.headers['authorization'], contains('/20261231/auto/s3/aws4_request'));
    expect('${put.headers}', isNot(contains(s3Access.secretAccessKey)));
    expect(await read(b), ['è uno']);
    expect(b.mayBePlain, isFalse);
  });

  test('a write names the ETag read, the next one that of the write before', () async {
    s3.put('one');
    final b = await backend();
    await b.read();
    await b.write('two');
    await b.write('three');
    expect(s3.file, 'three');
    final named = [for (final r in s3.requests.skip(1)) r.headers['if-match']];
    expect(named, everyElement(isNotNull));
    expect(named.toSet(), hasLength(2));
  });

  test('changed, created or deleted since: a conflict, and nothing is written', () async {
    final b = await backend();
    await b.read();
    s3.put('other');
    expect(await refused(b.write('mine')), isA<SettingsConflictFailure>());
    expect(s3.file, 'other');
    await b.read();
    s3.put(null);
    expect(await refused(b.write('mine')), isA<SettingsConflictFailure>());
    s3.answer = (r) => r.method == 'PUT' ? FakeS3.refusal(404, 'NoSuchKey') : null;
    expect(await refused(b.write('mine')), isA<SettingsConflictFailure>(), reason: 'as AWS says it');
    expect(s3.file, isNull);
  });

  test('new keys saved for the space are used at once', () async {
    final b = await backend(
      access: S3Access(bucket: s3Access.bucket, accessKeyId: 'old', secretAccessKey: 'old'),
    );
    expect(await refused(b.read()), isA<AuthFailure>());
    await S3Credentials(s3Access).write(keychain, space.id);
    expect(await read(b), isEmpty);
    await S3Credentials.delete(keychain, space.id);
    expect(await refused(b.read()), isA<AuthFailure>());
  });

  test('never in clear: an endpoint without HTTPS gets no request', () async {
    final b = await backend(
      access: S3Access(
        bucket: S3Bucket(endpoint: Uri.parse('http://acme.example'), name: 'postino'),
        accessKeyId: 'a',
        secretAccessKey: 'b',
      ),
    );
    expect(await refused(b.read()), isA<UnexpectedFailure>());
    expect(s3.requests, isEmpty);
  });

  test('no network, a TLS error or no answer: offline', () async {
    for (final e in [http.ClientException('x'), const HandshakeException('x')]) {
      final b = await backend(client: MockClient((_) async => throw e));
      expect(await refused(b.read()), isA<OfflineFailure>());
    }
    final silent = await backend(client: MockClient((_) => Completer<http.Response>().future));
    fakeAsync((time) {
      Failure? failure;
      unawaited(refused(silent.read()).then((f) => failure = f));
      time.elapse(const Duration(seconds: 31));
      expect(failure, isA<OfflineFailure>());
    });
  });

  test('the keys never show in a text', () {
    for (final o in [s3Access, S3Credentials(s3Access)]) {
      expect('$o', allOf(isNot(contains('ada')), isNot(contains('acme'))));
    }
  });
}
