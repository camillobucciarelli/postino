// Why an S3 API refused (#463): one outcome for each thing the user can put right.
import 'package:flutter_test/flutter_test.dart';
import 'package:postino/core/data/s3/s3_failure.dart';
import 'package:postino/core/domain/result.dart';

import '../../../support/fake_s3.dart';

void main() {
  final now = DateTime.utc(2026, 12, 31, 12);
  Failure of(int status, [String? code, String message = '', String? date]) =>
      s3Failure(FakeS3.refusal(status, code, message: message, headers: {'date': ?date}), now);

  test('the problems of the bucket', () {
    for (final (status, code, problem) in [
      (404, 'NoSuchBucket', BucketProblem.missing),
      (400, 'InvalidBucketName', BucketProblem.missing),
      (403, 'AccessDenied', BucketProblem.denied),
      (400, 'AuthorizationHeaderMalformed', BucketProblem.region),
      (301, 'PermanentRedirect', BucketProblem.region),
      (307, null, BucketProblem.region),
      (403, 'RequestTimeTooSkewed', BucketProblem.clock),
      (501, 'NotImplemented', BucketProblem.unconditional),
    ]) {
      expect(of(status, code), BucketFailureMatcher(problem), reason: '$status $code');
    }
  });

  test('wrong keys, never named in the reason', () {
    for (final (status, code) in [(401, 'Unauthorized'), (403, 'InvalidAccessKeyId'), (403, 'SignatureDoesNotMatch')]) {
      expect('${of(status, code)}', 'AuthFailure(S3: HTTP $status $code)');
    }
    expect(of(400, 'InvalidArgument', 'Credential access key has length 3, should be 32'), isA<AuthFailure>());
    expect(of(400, 'InvalidArgument', 'something else'), isA<UnexpectedFailure>());
  });

  test('a refusal far from the time of the service is about the clock, whatever its code', () {
    const early = 'Thu, 31 Dec 2026 11:40:00 GMT';
    expect(of(403, 'SignatureDoesNotMatch', '', early), const BucketFailureMatcher(BucketProblem.clock));
    expect(
      of(403, 'AccessDenied', '', 'Thu, 31 Dec 2026 11:59:00 GMT'),
      const BucketFailureMatcher(BucketProblem.denied),
    );
    expect(of(403, 'AccessDenied', '', 'yesterday'), const BucketFailureMatcher(BucketProblem.denied));
    expect(of(404, 'NoSuchKey', '', early), isA<NotFoundFailure>());
  });

  test('the trouble of the service, and the conditions of a write', () {
    expect(of(429), isA<RateLimitFailure>());
    expect(of(503, 'SlowDown'), isA<RateLimitFailure>());
    expect(of(500, 'InternalError'), isA<OfflineFailure>());
    expect(of(507), isA<SpaceFullFailure>());
    expect(of(412, 'PreconditionFailed'), isA<SettingsConflictFailure>());
    expect(of(409, 'ConditionalRequestConflict'), isA<SettingsConflictFailure>());
    expect(of(404), isA<UnexpectedFailure>(), reason: 'not an S3 API: never taken for a file that is not there');
  });
}

class const BucketFailureMatcher(final BucketProblem problem) extends Matcher {
  @override
  bool matches(Object? item, Map<Object?, Object?> _) => item is BucketFailure && item.problem == problem;

  @override
  Description describe(Description d) => d.add('BucketFailure($problem)');
}
