// Trying a bucket before it becomes the Spazio di sincronizzazione (#463, ADR 0026).
import 'package:flutter_test/flutter_test.dart';
import 'package:postino/core/data/s3/s3_probe.dart';
import 'package:postino/core/domain/result.dart';
import 'package:postino/core/domain/s3_access.dart';
import 'package:postino/core/domain/s3_bucket.dart';

import '../../../support/fake_platform.dart';
import '../../../support/fake_s3.dart';

void main() {
  late FakeS3 s3;
  Future<Failure?> check([S3Access? access]) async {
    final probe = S3Probe(s3.client, FakeClock(DateTime.utc(2026, 12, 31, 12)), pause: Duration.zero);
    return switch (await probe.check(access ?? s3Access)) {
      Ok() => null,
      Err(:final failure) => failure,
    };
  }

  Matcher bucket(BucketProblem problem) => isA<BucketFailure>().having((f) => f.problem, 'problem', problem);

  setUp(() => s3 = FakeS3()..put('the file of another device'));

  test('a good bucket: nothing is left in it, and the file there is never named', () async {
    expect(await check(), isNull);
    expect(s3.objects, {'postino-settings.json': 'the file of another device'});
    expect(s3.requests.where((r) => r.url.path.contains('settings')), isEmpty);
    expect(s3.requests.last.method, 'DELETE');
    final first = s3.requests.first.url;
    await check();
    expect(s3.requests.last.url, isNot(first), reason: 'two devices never try the same object');
  });

  test('a service that ignores the conditions is refused, and the object goes', () async {
    s3.conditional = false;
    expect(await check(), bucket(BucketProblem.unconditional));
    expect(s3.objects, hasLength(1));
  });

  test('a service that knows only one of the two conditions is refused too', () async {
    s3.answer = (r) => r.headers.containsKey('if-match') ? FakeS3.refusal(501, 'NotImplemented') : null;
    expect(await check(), bucket(BucketProblem.unconditional));
    s3.answer = (r) => r.headers.containsKey('if-match') ? FakeS3.refusal(412, 'PreconditionFailed') : null;
    expect(await check(), bucket(BucketProblem.unconditional), reason: 'even the right ETag fails');
  });

  test('wrong keys, no bucket, keys that only read', () async {
    expect(
      await check(S3Access(bucket: s3Access.bucket, accessKeyId: 'id-of-ada', secretAccessKey: 'x')),
      isA<AuthFailure>(),
    );
    expect(
      await check(
        S3Access(
          bucket: S3Bucket(endpoint: s3Access.bucket.endpoint, name: 'other'),
          accessKeyId: s3Access.accessKeyId,
          secretAccessKey: s3Access.secretAccessKey,
        ),
      ),
      bucket(BucketProblem.missing),
    );
    s3.answer = (r) => r.method == 'GET' ? null : FakeS3.refusal(403, 'AccessDenied');
    expect(await check(), bucket(BucketProblem.denied));
  });

  test('R2 takes one write a second on an object: the probe waits, but not forever', () async {
    s3.limited = 2;
    expect(await check(), isNull);
    s3.limited = 100;
    expect(await check(), isA<RateLimitFailure>());
  });

  test('an address that is not an S3 API', () async {
    s3.answer = (_) => FakeS3.refusal(404, null);
    expect(await check(), isA<UnexpectedFailure>());
    s3.answer = (_) => FakeS3.refusal(200, null);
    expect(await check(), isA<UnexpectedFailure>());
  });

  test('an object that cannot be deleted does not stop the connection', () async {
    s3.answer = (r) => r.method == 'DELETE' ? FakeS3.refusal(403, 'AccessDenied') : null;
    expect(await check(), isNull);
  });
}
