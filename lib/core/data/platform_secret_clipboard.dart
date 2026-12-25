import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:injectable/injectable.dart';
import 'package:secret_clipboard/secret_clipboard.dart';

import '../domain/secret_clipboard.dart';

/// Android marks the text as sensitive and copies from a background engine too (`packages/secret_clipboard`);
/// elsewhere Flutter's own clipboard.
@LazySingleton(as: SecretClipboard, env: [Environment.prod])
class PlatformSecretClipboard() implements SecretClipboard {
  @override
  Future<void> copy(String text) => !kIsWeb && defaultTargetPlatform == TargetPlatform.android
      ? copySecret(text)
      : Clipboard.setData(ClipboardData(text: text));
}
