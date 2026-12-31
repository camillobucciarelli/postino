import 'package:flutter/widgets.dart';

import '../../../core/domain/s3_access.dart';
import '../../../core/domain/s3_bucket.dart';
import '../../../core/domain/s3_endpoint.dart';
import '../../../i18n/strings.g.dart';

/// What the user typed in the form of a bucket; [validate] gives the access or sets the errors of the fields.
class BucketDraft(S3Bucket? bucket) {
  /// From [bucket], to connect it again: its keys are always typed.
  this
    : endpoint = TextEditingController(text: bucket == null ? null : '${bucket.endpoint}'),
      name = TextEditingController(text: bucket?.name),
      region = TextEditingController(text: bucket?.region ?? S3Bucket.autoRegion);

  final TextEditingController endpoint;
  final TextEditingController name;
  final TextEditingController region;
  final id = TextEditingController();
  final secret = TextEditingController();

  final endpointFocus = FocusNode();
  final nameFocus = FocusNode();
  final idFocus = FocusNode();
  final secretFocus = FocusNode();
  final regionFocus = FocusNode();

  String? endpointError;
  String? nameError;
  String? regionError;
  String? idError;
  String? secretError;

  /// The first field with an error, from the top of the form.
  FocusNode? get firstWrong => switch (null) {
    _ when endpointError != null => endpointFocus,
    _ when nameError != null => nameFocus,
    _ when idError != null => idFocus,
    _ when secretError != null => secretFocus,
    _ when regionError != null => regionFocus,
    _ => null,
  };

  /// The access typed, or null after setting the errors.
  S3Access? validate(Translations t) {
    final parsed = S3Endpoint.parse(endpoint.text);
    // Pasted from Cloudflare, the endpoint may bring the bucket.
    if (name.text.trim().isEmpty) name.text = parsed?.bucket ?? '';
    final bucket = name.text.trim();
    final place = region.text.trim().isEmpty ? S3Bucket.autoRegion : region.text.trim();
    endpointError = switch (parsed) {
      _ when S3Endpoint.isInsecure(endpoint.text) => t.bucket.insecureEndpoint,
      null => t.bucket.invalidEndpoint,
      S3Endpoint(bucket: final inside?) when inside != bucket => t.bucket.otherBucket,
      _ => null,
    };
    nameError = S3Endpoint.isBucketName(bucket) ? null : t.bucket.invalidName;
    regionError = RegExp(r'^[A-Za-z0-9-]+$').hasMatch(place) ? null : t.bucket.invalidRegion;
    // They travel in a header: nothing but visible ASCII.
    final key = RegExp(r'^[\x21-\x7e]+$');
    idError = key.hasMatch(id.text.trim()) ? null : t.bucket.invalidKey;
    secretError = key.hasMatch(secret.text.trim()) ? null : t.bucket.invalidKey;
    final errors = [endpointError, nameError, regionError, idError, secretError];
    if (parsed == null || errors.any((e) => e != null)) return null;
    return S3Access(
      bucket: S3Bucket(endpoint: parsed.uri, name: bucket, region: place),
      accessKeyId: id.text.trim(),
      secretAccessKey: secret.text.trim(),
    );
  }

  void dispose() {
    for (final c in [endpoint, name, region, id, secret]) {
      c.dispose();
    }
    for (final f in [endpointFocus, nameFocus, idFocus, secretFocus, regionFocus]) {
      f.dispose();
    }
  }
}
