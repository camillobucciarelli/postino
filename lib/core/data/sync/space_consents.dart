import 'package:injectable/injectable.dart';

import '../../domain/dropbox_consent.dart';
import '../../domain/google_consent.dart';
import '../../domain/oauth_grant.dart';
import '../../domain/result.dart';
import '../../domain/space_consent.dart';
import '../../domain/sync_space.dart';

/// The one place that picks the consent of a service that hosts a Spazio di sincronizzazione (ADR 0026).
@LazySingleton(as: SpaceConsent)
class SpaceConsents(final GoogleConsent _google, final DropboxConsent _dropbox) implements SpaceConsent {
  @override
  List<SyncService> get services => [
    for (final service in SyncService.values)
      if (switch (service) {
        SyncService.drive => true,
        SyncService.dropbox => _dropbox.available,
        SyncService.s3 => true,
      })
        service,
  ];

  @override
  Future<Result<OAuthGrant>> run(SyncService service, {bool anotherAccount = false}) => switch (service) {
    // Google always shows its account chooser.
    SyncService.drive => _google.drive(),
    SyncService.dropbox => _dropbox.run(anotherAccount: anotherAccount),
    // Its keys come from the user, through `connectBucket`.
    SyncService.s3 => Future.value(const Err(UnexpectedFailure('S3 has no consent'))),
  };
}
