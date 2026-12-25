// Impostazioni › Orari di Posticipa (#443): the times shown, chosen with the system's picker and kept.
import 'dart:async';

// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:postino/core/domain/snooze_times_repository.dart';
import 'package:postino/i18n/strings.g.dart';
import 'package:postino/main.dart';
import 'package:routefly/routefly.dart';

import '../../support/harness.dart';

void main() {
  testWidgets('the morning, 08:00 until chosen, becomes 09:30 and is kept', (tester) async {
    tester.view
      ..physicalSize = const Size(1200, 1800)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final h = await Harness.create();
    await h.addAccount('a1');
    LocaleSettings.setLocaleSync(AppLocale.it);
    await tester.pumpWidget(TranslationProvider(child: const PostinoApp()));
    unawaited(Routefly.navigate(routePaths.posta.path));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('drawer-impostazioni')));
    await tester.pumpAndSettle();
    final entry = find.byKey(const ValueKey('settings-snooze-times'));
    await tester.ensureVisible(entry);
    await tester.pumpAndSettle();
    await tester.tap(entry);
    await tester.pumpAndSettle();
    expect(find.text('08:00 · Domani e Lunedì'), findsOneWidget);
    expect(find.text('18:00 · Stasera e Domani sera'), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('snooze-morning')));
    await tester.pumpAndSettle();
    // From the dial to the fields.
    await tester.tap(
      find.descendant(of: find.byType(TimePickerDialog), matching: find.byIcon(Icons.keyboard_outlined)),
    );
    await tester.pumpAndSettle();
    final fields = find.descendant(of: find.byType(TimePickerDialog), matching: find.byType(TextField));
    await tester.enterText(fields.first, '9');
    await tester.enterText(fields.last, '30');
    await tester.tap(find.text('OK'));
    await tester.pumpAndSettle();
    expect(find.text('09:30 · Domani e Lunedì'), findsOneWidget);
    final kept = await tester.runAsync(() => getIt<SnoozeTimesRepository>().watch().first);
    expect(kept, (morning: 9 * 60 + 30, evening: 18 * 60));
  });
}
