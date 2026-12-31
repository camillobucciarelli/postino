import 'package:equatable/equatable.dart';

import 'account.dart';

/// Il servizio cloud che può ospitare il file delle Impostazioni di Postino (ADR 0026).
enum SyncService() {
  /// Google Drive, nella cartella nascosta riservata all'app.
  drive,

  /// Dropbox, nella cartella dell'app: l'utente la vede.
  dropbox,

  /// Un bucket di un object storage con l'API S3, che l'utente apre con le proprie chiavi.
  s3,
}

/// Lo Spazio di sincronizzazione (ADR 0026): a service and the cloud account in it (for S3 the endpoint and the bucket), never the service alone, so
/// another account is another space with its own token and backend. Not an Account: it has no mail.
class const SyncSpace(
  /// Il servizio che ospita il file.
  final SyncService service,

  /// Indirizzo dell'account cloud, normalizzato; per S3 `endpoint/bucket`.
  final String address,
) extends Equatable {
  /// Crea lo spazio di [address] su [service].
  this;

  /// The space at [address] as the service gives it, in any case.
  factory SyncSpace.of(SyncService service, String address) => SyncSpace(service, normalizedAddress(address));

  /// The space of [id]; null when it is not one this Postino knows.
  static SyncSpace? parse(String? id) {
    final colon = id?.indexOf(':') ?? -1;
    if (id == null || colon < 1 || colon == id.length - 1) return null;
    final service = SyncService.values.asNameMap()[id.substring(0, colon)];
    return service == null ? null : SyncSpace(service, id.substring(colon + 1));
  }

  /// `service:address`: the key of its token, its backend and its status. Never the id of an Account, whose prefix is
  /// a Provider.
  String get id => '${service.name}:$address';

  @override
  List<Object?> get props => [service, address];
}
