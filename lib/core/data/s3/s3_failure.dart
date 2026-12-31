import 'dart:io' show HttpDate, HttpException;

import 'package:http/http.dart' as http;

import '../../domain/result.dart';

/// The code of the error in [r], a name of the S3 API and never the user's data; null without one.
String? s3ErrorCode(http.Response r) => RegExp(r'<Code>\s*([A-Za-z0-9]+)\s*</Code>').firstMatch(r.body)?.group(1);

/// Why an S3 API refused a call made at [now]: by the code of its error, else by the HTTP status.
Failure s3Failure(http.Response r, DateTime now) {
  final code = s3ErrorCode(r);
  final what = 'S3: HTTP ${r.statusCode}${code == null ? '' : ' $code'}';
  // A signature lives 15 minutes, and not every service says that this is why it refused.
  if (r.statusCode == 403 && _skew(r, now) > const Duration(minutes: 14)) {
    return const BucketFailure(BucketProblem.clock);
  }
  return switch (code) {
    'RequestTimeTooSkewed' || 'RequestExpired' || 'ExpiredRequest' => const BucketFailure(BucketProblem.clock),
    'NoSuchBucket' || 'InvalidBucketName' => const BucketFailure(BucketProblem.missing),
    'AuthorizationHeaderMalformed' ||
    'PermanentRedirect' ||
    'TemporaryRedirect' ||
    'InvalidRegionName' => const BucketFailure(BucketProblem.region),
    'NotImplemented' => const BucketFailure(BucketProblem.unconditional),
    'InvalidAccessKeyId' || 'SignatureDoesNotMatch' || 'Unauthorized' => AuthFailure(reason: what),
    // R2 refuses so an Access Key ID that is not one of its own.
    'InvalidArgument' when r.body.contains('Credential access key') => AuthFailure(reason: what),
    'SlowDown' || 'TooManyRequests' => const RateLimitFailure(),
    'NoSuchKey' => const NotFoundFailure(),
    'PreconditionFailed' || 'ConditionalRequestConflict' => const SettingsConflictFailure(),
    'QuotaExceeded' => const SpaceFullFailure(),
    _ => switch (r.statusCode) {
      301 || 302 || 307 || 308 => const BucketFailure(BucketProblem.region),
      401 => AuthFailure(reason: what),
      403 => const BucketFailure(BucketProblem.denied),
      412 => const SettingsConflictFailure(),
      429 => const RateLimitFailure(),
      501 => const BucketFailure(BucketProblem.unconditional),
      507 => const SpaceFullFailure(),
      // The service's own trouble: tried again by the next cycle.
      >= 500 => OfflineFailure(detail: what),
      _ => UnexpectedFailure(what),
    },
  };
}

/// How far [now] is from the time of the service, as its answer says it.
Duration _skew(http.Response r, DateTime now) {
  try {
    return switch (r.headers['date']) {
      final date? => HttpDate.parse(date).difference(now).abs(),
      null => Duration.zero,
    };
  } on HttpException catch (_) {
    return Duration.zero;
  }
}
