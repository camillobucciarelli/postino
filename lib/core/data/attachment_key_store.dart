import 'package:injectable/injectable.dart';

import '../domain/platform_services.dart';
import 'attachment_crypto.dart';

/// The key of the attachments kept on the device, in the keychain: one for the cache (#34) and for the files added to
/// the Bozze (#416). A single loader, so the two never create a key each, the second losing what the first encrypted.
@lazySingleton
class AttachmentKeyStore(final SecureStore _keychain) {
  static const _name = 'attachments_key';

  /// Loaded once; a keychain error is not remembered, so the next try asks again.
  Future<AttachmentKeys>? _keys;

  Future<AttachmentKeys> get keys => _keys ??= _load();

  Future<AttachmentKeys> _load() async {
    try {
      var key = await _keychain.read(_name);
      if (key == null) {
        key = newAttachmentKeyHex();
        await _keychain.write(_name, key);
      }
      return attachmentKeysFromHex(key);
    } catch (_) {
      _keys = null;
      rethrow;
    }
  }
}
