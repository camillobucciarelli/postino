import 'dart:convert';
import 'dart:math';

import 'package:http/http.dart' as http;
import 'package:injectable/injectable.dart';

import '../../domain/platform_services.dart';
import '../../domain/result.dart';
import '../../domain/s3_access.dart';
import '../oauth/oauth_failed.dart';
import '../oauth/oauth_guard.dart';
import 's3_http.dart';

/// Tries a bucket before it becomes a Spazio di sincronizzazione (ADR 0026): reading, writing, and refusing a write
/// whose condition does not hold, without which two devices would overwrite each other. On an object of its own, with a
/// name nobody else has, deleted at the end: the file of the Impostazioni is never touched.
@lazySingleton
class S3Probe(
  final http.Client _http,
  final Clock _clock, {
  @ignoreParam final Duration _pause = const Duration(milliseconds: 1200),
}) {
  static const _tries = 4;

  /// The [Failure] that says what is wrong with [access], if anything is.
  Future<Result<void>> check(S3Access access) => oauthGuard(() async {
    final s3 = S3Http(() async => access, _http, _clock);
    final random = Random.secure();
    final key = 'postino-prova-${[for (var i = 0; i < 4; i++) random.nextInt(1 << 16).toRadixString(16)].join('-')}';

    if (await _refusal(() => s3.send('GET', key)) is! NotFoundFailure) {
      return const Err(UnexpectedFailure('S3: an object that was never written'));
    }
    try {
      final first = await _put(s3, key, 'uno', {'if-none-match': '*'});
      // Both must be refused: the object is there now, and this is not its ETag.
      for (final condition in [
        {'if-none-match': '*'},
        {'if-match': '"${'0' * 32}"'},
      ]) {
        if (await _refusal(() => _put(s3, key, 'due', condition)) is! SettingsConflictFailure) {
          return const Err(BucketFailure(BucketProblem.unconditional));
        }
      }
      // The ETag of a read must open a write, as in a cycle.
      final read = await s3.send('GET', key);
      if (read.body != 'uno' || first.headers['etag'] == null) {
        return const Err(UnexpectedFailure('S3: not what was written'));
      }
      await _put(s3, key, 'tre', {'if-match': read.headers['etag'] ?? ''});
      return const Ok(null);
    } on OAuthFailed catch (e) {
      // A true condition refused is a service that does not keep them either.
      if (e.failure is! SettingsConflictFailure) rethrow;
      return const Err(BucketFailure(BucketProblem.unconditional));
    } finally {
      await _forget(s3, key);
    }
  });

  Future<http.Response> _put(S3Http s3, String key, String text, Map<String, String> condition) =>
      _patiently(() => s3.send('PUT', key, headers: condition, body: utf8.encode(text)));

  /// R2 takes one write a second on the same object, and says so with a rate limit.
  Future<http.Response> _patiently(Future<http.Response> Function() write) async {
    for (var i = 1; ; i++) {
      try {
        return await write();
      } on OAuthFailed catch (e) {
        if (e.failure is! RateLimitFailure || i == _tries) rethrow;
        await Future<void>.delayed(_pause);
      }
    }
  }

  /// Why [call] was refused, when it is about the object; null when it went through. Any other failure ends the probe.
  Future<Failure?> _refusal(Future<http.Response> Function() call) async {
    try {
      await call();
      return null;
    } on OAuthFailed catch (e) {
      if (e.failure is NotFoundFailure || e.failure is SettingsConflictFailure) return e.failure;
      rethrow;
    }
  }

  /// Best effort: a small object left behind harms nothing, and its name says whose it is.
  Future<void> _forget(S3Http s3, String key) async {
    try {
      await _patiently(() => s3.send('DELETE', key));
    } on Object catch (_) {}
  }
}
