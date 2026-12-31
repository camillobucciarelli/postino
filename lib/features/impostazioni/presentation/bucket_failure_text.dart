import 'package:flutter/widgets.dart';

import '../../../core/domain/result.dart';
import '../../../i18n/strings.g.dart';

/// What [problem] of a bucket means for the user, and what to put right.
String bucketProblemText(BuildContext context, BucketProblem problem) {
  final t = context.t.bucket;
  return switch (problem) {
    BucketProblem.missing => t.missing,
    BucketProblem.denied => t.denied,
    BucketProblem.region => t.wrongRegion,
    BucketProblem.clock => t.clock,
    BucketProblem.unconditional => t.unconditional,
  };
}

/// Why trying a bucket failed; null for a failure that is not about it.
String? bucketFailureText(BuildContext context, Failure failure) => switch (failure) {
  BucketFailure(:final problem) => bucketProblemText(context, problem),
  AuthFailure() => context.t.bucket.wrongKeys,
  // A wrong endpoint, no network or the service down: they look the same from here.
  OfflineFailure() => context.t.bucket.unreachable,
  UnexpectedFailure() => context.t.bucket.failed,
  _ => null,
};
