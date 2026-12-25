/// Android's clipboard for a text that is a secret (#466): a plugin, not a channel of the app's engine, because the
/// button of a notification runs in an engine of its own, which registers only the plugins.
library;

import 'package:flutter/services.dart';

/// The channel of the Android side; tests answer on it.
const secretClipboardChannel = MethodChannel('it.postino/secret_clipboard');

/// Copies [text] marked as sensitive: the system hides it from its clipboard preview (Android 13+). Android only.
/// Throws a [PlatformException] when the system refuses.
Future<void> copySecret(String text) => secretClipboardChannel.invokeMethod<void>('copy', text);
