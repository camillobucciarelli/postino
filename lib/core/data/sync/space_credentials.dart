import '../../domain/platform_services.dart';

/// What opens a Spazio di sincronizzazione (ADR 0026): the token of its cloud account, or the keys of its bucket.
abstract interface class SpaceCredentials() {
  /// Interfaccia: nessuno stato da costruire.
  this;

  /// Keeps them in [keychain] for the space [ownerId], the only place they are ever written to.
  Future<void> write(SecureStore keychain, String ownerId);
}
