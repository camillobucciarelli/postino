import 'account.dart';
import 'result.dart';
import 's3_access.dart';
import 's3_bucket.dart';
import 'sync_space.dart';

/// Asks the user whether to move from the space [from] to [to], another cloud account.
typedef ConfirmSpaceChange = Future<bool> Function(SyncSpace from, SyncSpace to);

/// Collega e scollega lo Spazio di sincronizzazione di questo dispositivo (ADR 0026), senza toccare gli Account.
abstract interface class SyncSpaceRepository() {
  /// Interfaccia: nessuno stato da costruire.
  this;

  /// The services this build can connect, in the order the user sees them.
  List<SyncService> get services;

  /// The consent of [service], one that has it, for its file alone, then its space becomes the active one: a reconnection when it is the
  /// same as now, otherwise a change, which [confirmChange] must accept. Until the new token is saved nothing changes;
  /// the token of a space left is deleted. [CancelledFailure] when the user backs out of either, [DriveScopeFailure]
  /// when Google does not grant Drive. [anotherAccount] when the user wants to pick the cloud account again.
  Future<Result<SyncSpace>> connect(
    SyncService service, {
    required ConfirmSpaceChange confirmChange,
    bool anotherAccount = false,
  });

  /// Tries the bucket of [access], then it becomes the active space as with [connect]; its keys are kept only then. The
  /// failures say what is wrong: [AuthFailure] for the keys, [BucketFailure] for the rest. When [cancel] completes
  /// first nothing is saved.
  Future<Result<SyncSpace>> connectBucket(
    S3Access access, {
    required ConfirmSpaceChange confirmChange,
    Future<void>? cancel,
  });

  /// The bucket of the active space, to connect it again without typing it; null when the space is another service's.
  Future<S3Bucket?> bucket();

  /// Turns the sync off on this device and deletes the token, or the keys, of its space. The file stays for the other devices, and
  /// so does the Chiave di sincronizzazione; nothing is revoked at the service. On a failure the space stays.
  Future<Result<void>> disconnect();

  /// Whether the token of the active space still opens the mail of [account]: one copied from it by the migration, until
  /// the space is connected again. Removing the Account leaves that permission here.
  Future<bool> keepsMailPermissionOf(Account account);
}
