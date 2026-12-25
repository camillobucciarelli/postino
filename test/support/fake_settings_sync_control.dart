import 'package:flutter_test/flutter_test.dart';
import 'package:postino/core/domain/settings_sync_control.dart';

/// The sync of the Impostazioni, off: a cycle runs [onSync] only, what comes from the other devices.
class FakeSettingsSyncControl({final Future<void> Function()? onSync}) extends Fake implements SettingsSyncControl {
  /// The cycles asked.
  var cycles = 0;

  @override
  Future<void> syncNow() async {
    cycles++;
    await onSync?.call();
  }
}
