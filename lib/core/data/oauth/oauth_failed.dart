import '../../domain/result.dart';

/// A failed call of an HTTP adapter (Gmail, Drive, Graph, Dropbox, S3), unwound to its guard.
final class const OAuthFailed(final Failure failure) implements Exception {}
