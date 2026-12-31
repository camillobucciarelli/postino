import 'package:equatable/equatable.dart';

import 's3_bucket.dart';

/// A bucket and the keys that open it: they follow the rules of the token of a space, only in the keychain (ADR 0026).
class const S3Access({
  /// Il bucket.
  required final S3Bucket bucket,

  /// L'identificativo della coppia di chiavi.
  required final String accessKeyId,

  /// La chiave segreta: firma le richieste e non viaggia mai.
  required final String secretAccessKey,
}) extends Equatable {
  /// Crea l'accesso.
  this;

  /// Never stringified: the keys must not end up in logs.
  @override
  bool get stringify => false;

  @override
  List<Object?> get props => [bucket, accessKeyId, secretAccessKey];
}
