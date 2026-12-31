// The signature of an S3 request (#463) against the worked examples of the AWS documentation:
// https://docs.aws.amazon.com/AmazonS3/latest/API/sig-v4-header-based-auth.html
import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:postino/core/data/s3/s3_signer.dart';
import 'package:postino/core/domain/s3_access.dart';
import 'package:postino/core/domain/s3_bucket.dart';

void main() {
  // The documentation's own example keys, in two parts so that no scanner takes them for real ones.
  final access = S3Access(
    bucket: S3Bucket(endpoint: Uri.parse('https://examplebucket.s3.amazonaws.com'), name: 'x', region: 'us-east-1'),
    accessKeyId:
        'AKIAIOSFODNN7'
        'EXAMPLE',
    secretAccessKey:
        'wJalrXUtnFEMI/K7MDENG'
        '/bPxRfiCYEXAMPLEKEY',
  );
  final at = DateTime.utc(2013, 5, 24);

  test('a read', () {
    final signed = signS3Request(
      access,
      method: 'GET',
      url: Uri.parse('https://examplebucket.s3.amazonaws.com/test.txt'),
      at: at,
      headers: {'Range': 'bytes=0-9'},
    );
    expect(signed['x-amz-date'], '20130524T000000Z');
    expect(signed.containsKey('host'), isFalse, reason: 'the client writes it');
    expect(
      signed['authorization'],
      'AWS4-HMAC-SHA256 Credential=${access.accessKeyId}/20130524/us-east-1/s3/aws4_request, '
      'SignedHeaders=host;range;x-amz-content-sha256;x-amz-date, '
      'Signature=f0e8bdb87c964420e857bd35b5d6ed310bd44f0170aba48dd91039c6036bdb41',
    );
  });

  test('a write', () {
    final signed = signS3Request(
      access,
      method: 'PUT',
      url: Uri.parse('https://examplebucket.s3.amazonaws.com/test%24file.text'),
      at: at,
      headers: {'Date': 'Fri, 24 May 2013 00:00:00 GMT', 'x-amz-storage-class': 'REDUCED_REDUNDANCY'},
      body: utf8.encode('Welcome to Amazon S3.'),
    );
    expect(signed['x-amz-content-sha256'], '44ce7dd67c959e0d3524ffac1771dfbba87d2b6b4b4e99e42034a8b803f8b072');
    expect(
      signed['authorization'],
      endsWith('Signature=98ad721746da40c64f1a55b78f14c238d841ea1380cd77a1b5971af0ece108bd'),
    );
  });
}
