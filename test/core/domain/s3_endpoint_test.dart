// The endpoint and the bucket the user types (#463).
import 'package:flutter_test/flutter_test.dart';
import 'package:postino/core/domain/s3_bucket.dart';
import 'package:postino/core/domain/s3_endpoint.dart';
import 'package:postino/core/domain/sync_space.dart';

void main() {
  test('as Cloudflare shows it, with the bucket or without, and without a scheme', () {
    for (final (text, uri, bucket) in [
      ('https://acme.r2.cloudflarestorage.com', 'https://acme.r2.cloudflarestorage.com', null),
      (' https://Acme.eu.r2.cloudflarestorage.com/ ', 'https://acme.eu.r2.cloudflarestorage.com', null),
      ('https://acme.r2.cloudflarestorage.com/postino', 'https://acme.r2.cloudflarestorage.com', 'postino'),
      ('s3.example.com:9000', 'https://s3.example.com:9000', null),
    ]) {
      final e = S3Endpoint.parse(text)!;
      expect(('${e.uri}', e.bucket), (uri, bucket));
    }
  });

  test('anything else is no endpoint', () {
    for (final text in [
      '',
      'https://',
      'http://acme.example',
      'ftp://acme.example',
      'https://a b',
      'https://me:pw@acme.example',
      'https://acme.example/a/b',
      'https://acme.example/?x=1',
      'https://acme.example/#x',
    ]) {
      expect(S3Endpoint.parse(text), isNull, reason: text);
    }
    expect(S3Endpoint.isInsecure(' HTTP://acme.example'), isTrue);
    expect(S3Endpoint.isInsecure('https://acme.example'), isFalse);
  });

  test('the names of a bucket', () {
    for (final name in ['postino', 'a.b-c', 'My_Bucket', 'a1b', 'x' * 63]) {
      expect(S3Endpoint.isBucketName(name), isTrue, reason: name);
    }
    for (final name in ['', 'ab', '-ab', 'ab-', 'a/b', 'a b', 'à1b', 'x' * 64]) {
      expect(S3Endpoint.isBucketName(name), isFalse, reason: name);
    }
  });

  test('the space is the endpoint and the bucket, not the region', () {
    final uri = Uri.parse('https://s3.example.com:9000');
    final bucket = S3Bucket(endpoint: uri, name: 'postino', region: 'eu-west-1');
    expect(bucket.space.id, 's3:s3.example.com:9000/postino');
    expect(SyncSpace.parse(bucket.space.id), bucket.space);
    expect(S3Bucket.of(bucket.space), S3Bucket(endpoint: uri, name: 'postino'));
    expect(S3Bucket(endpoint: uri, name: 'My_Bucket').space.address, 's3.example.com:9000/My_Bucket');
    expect(S3Bucket.of(const SyncSpace(SyncService.drive, 'ada@gmail.com')), isNull);
    expect(S3Bucket.of(const SyncSpace(SyncService.s3, 'nothing')), isNull);
  });
}
