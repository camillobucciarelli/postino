// The picker of Posticipa (#443): goldens, one tap, the keyboard, and the text at 200%.
// ignore: deprecated_member_use
import 'package:flutter/cupertino.dart' show CupertinoDatePicker;
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:postino/design_system/design_system.dart';

import '../support/golden_grid.dart';

PostinoSnoozePicker _picker([void Function(String label)? onTap]) => PostinoSnoozePicker(
  title: 'Posticipa fino a…',
  options: [
    for (final (icon, label, time) in const [
      (PostinoIcons.clock, 'Stasera', '18:00'),
      (PostinoIcons.clock, 'Domani', '08:00'),
      (PostinoIcons.clock, 'Lunedì', '08:00'),
      (PostinoIcons.calendar, 'Scegli data…', null),
    ])
      PostinoSnoozeOption(icon: icon, label: label, time: time, onTap: () => onTap?.call(label)),
  ],
);

void main() {
  testComponentGoldens({
    'snooze_picker': _picker,
    'message_list_item_snoozed': () => const PostinoMessageTile(
      sender: 'Marco Lenti',
      subject: 'Preventivo aggiornato',
      preview: 'Ciao, ti allego il preventivo',
      time: '12 mar',
      unread: true,
      starred: false,
      semanticLabel: 'Non letto, Marco Lenti',
      snoozed: 'Posticipata',
    ),
  });

  late List<String> taken;

  Future<void> pump(WidgetTester tester, {double scale = 1}) async {
    taken = [];
    await tester.pumpWidget(
      MaterialApp(
        theme: PostinoTheme.light(),
        home: MediaQuery(
          data: MediaQueryData(size: const Size(800, 600), textScaler: TextScaler.linear(scale)),
          child: Material(
            child: Center(child: SizedBox(width: 360, height: 560, child: _picker(taken.add))),
          ),
        ),
      ),
    );
    await tester.pump();
  }

  testWidgets('each choice is one button that says its time, at least 88 high', (tester) async {
    final handle = tester.ensureSemantics();
    await pump(tester);
    expect(
      tester.getSemantics(find.text('Domani')),
      isSemantics(label: 'Domani\n08:00', isButton: true, isFocusable: true, hasTapAction: true),
    );
    expect(tester.getSize(find.byType(InkWell).first).height, greaterThanOrEqualTo(88));
    await tester.tap(find.text('Scegli data…'));
    expect(taken, ['Scegli data…']);
    handle.dispose();
  });

  testWidgets('the focus starts on the first; the arrows move it, Enter takes it', (tester) async {
    await pump(tester);
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
    await tester.pump();
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
    await tester.pump();
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    expect(taken, ['Stasera', 'Lunedì', 'Scegli data…']);
  });

  testWidgets('on iOS the day and the time are one wheel, with its two buttons', (tester) async {
    DateTime? chosen;
    await tester.pumpWidget(
      MaterialApp(
        theme: PostinoTheme.light().copyWith(platform: TargetPlatform.iOS),
        home: Builder(
          builder: (context) => TextButton(
            onPressed: () async => chosen = await showPostinoDateTimePicker(
              context,
              earliest: DateTime(2026, 10, 28, 10, 5),
              initial: DateTime(2026, 10, 28, 11),
              title: 'Quando deve tornare?',
              confirmLabel: 'Posticipa',
              cancelLabel: 'Annulla',
            ),
            child: const Text('apri'),
          ),
        ),
      ),
    );
    await tester.tap(find.text('apri'));
    await tester.pumpAndSettle();
    final wheel = tester.widget<CupertinoDatePicker>(find.byType(CupertinoDatePicker));
    expect(wheel.initialDateTime, DateTime(2026, 10, 28, 11));
    expect(wheel.minimumDate, DateTime(2026, 10, 28, 10, 5), reason: '10:30 can be chosen');
    await tester.tap(find.text('Annulla'));
    await tester.pumpAndSettle();
    expect(chosen, isNull);
    await tester.tap(find.text('apri'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Posticipa'));
    await tester.pumpAndSettle();
    expect(chosen, DateTime(2026, 10, 28, 11));
  });

  testWidgets('at 200% the choices are one under the other, whole', (tester) async {
    await pump(tester, scale: 2);
    expect(tester.takeException(), isNull);
    expect(tester.getTopLeft(find.text('Domani')).dx, tester.getTopLeft(find.text('Stasera')).dx);
  });
}
