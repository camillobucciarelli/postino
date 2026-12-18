// Impostazioni › Account › Notifiche (#413): one switch for each Etichetta that can notify, named for the screen
// reader by Etichetta and Account, reached and flipped by keyboard.

import 'dart:async';

// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:postino/core/data/sync_engine.dart';
import 'package:postino/core/domain/message.dart';
import 'package:postino/core/domain/settings_repository.dart';
import 'package:postino/design_system/design_system.dart';
import 'package:postino/i18n/strings.g.dart';
import 'package:postino/main.dart';
import 'package:routefly/routefly.dart';

import '../../support/harness.dart';

Finder _row(String labelId) => find.byKey(ValueKey('notification-label-$labelId'));

void main() {
  testWidgets('inbox on and the others off by default; the keyboard flips a switch', (tester) async {
    final semantics = tester.ensureSemantics();
    tester.view
      ..physicalSize = const Size(1200, 900)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final h = await Harness.create();
    await h.addAccount('a1');
    await getIt<SyncEngine>().syncAll();
    LocaleSettings.setLocaleSync(AppLocale.it);
    await tester.pumpWidget(TranslationProvider(child: const PostinoApp()));
    unawaited(Routefly.navigate(routePaths.posta.path));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('drawer-impostazioni')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('settings-notifications-a1')));
    await tester.pumpAndSettle();

    bool on(String id) => tester.widget<PostinoSwitchRow>(_row(id)).value;
    expect(find.byType(PostinoSwitchRow), findsNWidgets(3));
    expect(on(inboxLabelId), isTrue);
    expect(on(spamLabelId), isFalse);
    expect(on('Label_12'), isFalse);
    expect(
      tester.getSemantics(_row('Label_12')),
      matchesSemantics(
        label: 'Viaggi, a1@example.com',
        hasToggledState: true,
        hasTapAction: true,
        hasFocusAction: true,
        hasEnabledState: true,
        isEnabled: true,
        isFocusable: true,
      ),
    );

    // Tab to the row of Viaggi, then Space (ADR 0014).
    bool focused() =>
        FocusManager.instance.primaryFocus?.context?.findAncestorWidgetOfExactType<PostinoSwitchRow>()?.title ==
        'Viaggi';
    for (var i = 0; i < 20 && !focused(); i++) {
      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      await tester.pumpAndSettle();
    }
    expect(focused(), isTrue);
    await tester.sendKeyEvent(LogicalKeyboardKey.space);
    await tester.pumpAndSettle();

    expect(on('Label_12'), isTrue);
    expect(await getIt<SettingsRepository>().notificationLabels('a1'), {inboxLabelId, 'Label_12'});
    semantics.dispose();
  });
}
