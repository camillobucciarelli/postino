import 'package:injectable/injectable.dart';

import 'access_code.dart';
import 'secret_clipboard.dart';
import 'settings_repository.dart';

/// What copying a Codice di accesso leaves to do with its message.
enum CodeCopied() {
  /// The OS refused the copy: the message stays, or the code would be lost.
  failed,

  /// Copied; the user keeps the messages.
  keepMessage,

  /// Copied; the message goes to the Cestino.
  deleteMessage,
}

/// Copies a Codice di accesso (#466), from the list, the message or its notification, and says whether its message is
/// to be deleted, as the Impostazioni del dispositivo say. Deleting is the caller's: with Annulla in the app, without
/// from a notification.
@injectable
class CopyAccessCodeUseCase(final SecretClipboard _clipboard, final SettingsRepository _settings) {
  /// Lega gli appunti all'impostazione.
  this;

  /// Copies [code].
  Future<CodeCopied> copy(AccessCode code) async {
    try {
      await _clipboard.copy(code.value);
    } on Object catch (_) {
      return CodeCopied.failed;
    }
    return await _settings.deletesCopiedCode() ? CodeCopied.deleteMessage : CodeCopied.keepMessage;
  }
}
