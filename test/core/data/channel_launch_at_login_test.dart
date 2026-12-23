// The macOS and Windows runner's answers to a change of the avvio al login (#38).

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:postino/core/data/desktop/channel_launch_at_login.dart';
import 'package:postino/core/domain/launch_at_login_needs_approval.dart';

void main() {
  final messenger = TestWidgetsFlutterBinding.ensureInitialized().defaultBinaryMessenger;
  tearDown(() => messenger.setMockMethodCallHandler(ChannelLaunchAtLogin.channel, null));

  void refuseWith(String code) => messenger.setMockMethodCallHandler(
    ChannelLaunchAtLogin.channel,
    (_) async => throw PlatformException(code: code),
  );

  test('requires_approval reads as a choice only the user can change', () async {
    refuseWith('requires_approval');
    await expectLater(ChannelLaunchAtLogin().setEnabled(enabled: true), throwsA(isA<LaunchAtLoginNeedsApproval>()));
  });

  test('any other refusal stays what the runner said', () async {
    refuseWith('failed');
    await expectLater(
      ChannelLaunchAtLogin().setEnabled(enabled: true),
      throwsA(isA<PlatformException>().having((e) => e.code, 'code', 'failed')),
    );
  });
}
