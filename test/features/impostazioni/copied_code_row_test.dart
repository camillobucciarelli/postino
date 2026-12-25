// Impostazioni del dispositivo › whether copying a Codice di accesso deletes its message (#466): on, until changed.
import 'package:flutter_test/flutter_test.dart';
import 'package:postino/core/domain/settings_repository.dart';
import 'package:postino/design_system/design_system.dart';
import 'package:postino/main.dart';

import 'device_settings_steps.dart';

void main() {
  testWidgets('on by default; switched off, it is remembered', (tester) async {
    await openPhoneDeviceSettings(tester);
    final row = find.byWidgetPredicate(
      (w) => w is PostinoSwitchRow && w.title == 'Elimina il messaggio dopo la copia del codice',
    );
    await tester.ensureVisible(row);
    expect(tester.widget<PostinoSwitchRow>(row).value, isTrue);

    await tester.tap(row);
    await tester.pumpAndSettle();

    expect(tester.widget<PostinoSwitchRow>(row).value, isFalse);
    expect(await tester.runAsync(() => getIt<SettingsRepository>().deletesCopiedCode()), isFalse);
  });
}
