import 'result.dart';
import 'sync_space.dart';

/// What a Spazio di sincronizzazione just connected holds for a device that wants to take from it. Nothing of it is
/// saved yet: its token is in memory only, and dropping this leaves nothing.
sealed class const FoundSpace(
  /// Lo spazio collegato.
  final SyncSpace space,
) {
  /// Costruttore delle varianti.
  this;
}

/// No file.
final class const EmptySpace(super.space) extends FoundSpace {
  /// Crea l'esito.
  this;
}

/// A file sealed with a key this device does not hold.
final class const LockedSpace(
  super.space, {

  /// The space opened with a codice di abbinamento; a [PairingCodeFailure] when the code does not open the file. It can
  /// be called again.
  required final Future<Result<OpenSpace>> Function(String code) open,
}) extends FoundSpace {
  /// Crea l'esito.
  this;
}

/// A file with its key: the one this device has already, or that of the code.
final class const OpenSpace(
  super.space, {

  /// Saves the token and the key and makes the space the active one; on a failure nothing is saved. The file wins over
  /// the Accounts removed here before.
  required final Future<Result<void>> Function() resume,
}) extends FoundSpace {
  /// Crea l'esito.
  this;
}
