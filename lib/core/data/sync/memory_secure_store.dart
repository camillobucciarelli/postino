import '../../domain/platform_services.dart';

/// A [SecureStore] that lives as long as the object: the token of a space the user has not taken yet.
class MemorySecureStore() implements SecureStore {
  final _values = <String, String>{};

  @override
  Future<String?> read(String key) async => _values[key];

  @override
  Future<void> write(String key, String value) async => _values[key] = value;

  @override
  Future<void> delete(String key) async => _values.remove(key);
}
