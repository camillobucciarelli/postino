// The clipboard for a Codice di accesso (#466): Android through its plugin, which marks it as sensitive; elsewhere
// Flutter's.
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:postino/core/data/platform_secret_clipboard.dart';
import 'package:secret_clipboard/secret_clipboard.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final messenger = TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
  late List<Object?> secret;
  late List<Object?> plain;

  setUp(() {
    secret = [];
    plain = [];
    messenger
      ..setMockMethodCallHandler(secretClipboardChannel, (c) async {
        secret.add((c.method, c.arguments));
        return null;
      })
      ..setMockMethodCallHandler(SystemChannels.platform, (c) async {
        plain.add((c.method, (c.arguments as Map)['text']));
        return null;
      });
  });
  tearDown(() {
    debugDefaultTargetPlatformOverride = null;
    messenger
      ..setMockMethodCallHandler(secretClipboardChannel, null)
      ..setMockMethodCallHandler(SystemChannels.platform, null);
  });

  test('Android: the plugin', () async {
    debugDefaultTargetPlatformOverride = TargetPlatform.android;
    await PlatformSecretClipboard().copy('482913');
    expect(secret, [('copy', '482913')]);
    expect(plain, isEmpty);
  });

  for (final platform in TargetPlatform.values.where((p) => p != TargetPlatform.android)) {
    test('${platform.name}: the clipboard of Flutter', () async {
      debugDefaultTargetPlatformOverride = platform;
      await PlatformSecretClipboard().copy('482913');
      expect(plain, [('Clipboard.setData', '482913')]);
      expect(secret, isEmpty);
    });
  }
}
