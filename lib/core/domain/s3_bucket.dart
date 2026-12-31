import 'package:equatable/equatable.dart';

import 'sync_space.dart';

/// A bucket of an object storage that speaks the S3 API, as a Spazio di sincronizzazione (ADR 0026), without its keys.
class const S3Bucket({
  /// L'indirizzo del servizio, solo HTTPS e senza percorso.
  required final Uri endpoint,

  /// Il nome del bucket.
  required final String name,

  /// La regione con cui si firmano le richieste.
  final String region = autoRegion,
}) extends Equatable {
  /// Crea il bucket.
  this;

  /// The region of Cloudflare R2, and the default.
  static const autoRegion = 'auto';

  /// The bucket that [space] names, with the default region; null when it is of another service.
  static S3Bucket? of(SyncSpace space) {
    final slash = space.address.indexOf('/');
    if (space.service != SyncService.s3 || slash < 1) return null;
    final endpoint = Uri.tryParse('https://${space.address.substring(0, slash)}');
    return endpoint == null ? null : S3Bucket(endpoint: endpoint, name: space.address.substring(slash + 1));
  }

  /// The endpoint and the bucket are the space: other keys, or another region, open the same one. The name as it is:
  /// an old AWS bucket may tell capitals apart.
  SyncSpace get space => SyncSpace(SyncService.s3, '${endpoint.authority}/$name');

  @override
  List<Object?> get props => [endpoint, name, region];
}
