// What opens over the panel of the compositore and goes with its own page (#425): the form of a Regola and the pickers
// of a day and a time.
// ignore: deprecated_member_use
import 'package:flutter/material.dart' show DatePickerDialog, TimePickerDialog;
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get_it/get_it.dart';
import 'package:postino/app/posta/posta_routes.dart';
import 'package:postino/core/domain/rules/rules_backend.dart';
import 'package:postino/design_system/design_system.dart';
import 'package:postino/features/impostazioni/presentation/rule_page_view.dart';
import 'package:postino/features/posta/presentation/search_screen.dart';
import 'package:postino/features/posta/presentation/triage_screen.dart';

import '../../support/fake_mail_provider.dart';
import '../../support/fake_rules_backend.dart';
import '../../support/open_draft.dart';
import '../../support/panel_steps.dart';

/// The form of a Regola, from its sheet in the Sessione, with a Bozza in the bar.
Future<void> _ruleForm(WidgetTester tester) async {
  await start(tester);
  GetIt.I.registerSingleton<RulesBackend>(FakeRulesBackend(), instanceName: 'a1');
  for (var i = 0; i < 4; i++) {
    gmail.deliver(msg('s$i', subject: 'Scheda $i', date: DateTime.utc(2026, 10, 1, 9, i)));
  }
  await write(tester, 'Saluti');
  openTriage();
  await settle(tester);
  await settle(tester);
  for (final key in ['triage-left', 'triage-left']) {
    await tapOn(tester, find.byKey(ValueKey(key)));
  }
  await tapOn(tester, find.widgetWithText(PostinoButton, 'Crea Regola'));
  await tapOn(tester, find.byKey(const ValueKey('triage-rule-edit')));
  expect(find.byType(RulePageView).hitTestable(), findsOneWidget);
}

/// «Scegli data…» for a Conversazione of the Ricerca, over an open panel.
Future<void> _pickDay(WidgetTester tester) async {
  await start(tester);
  openSearch();
  await settle(tester);
  await tester.enterText(find.byType(EditableText).last, 'cena');
  await settle(tester);
  await settle(tester);
  await tapOn(tester, row('m1'));
  await press(tester, LogicalKeyboardKey.keyC);
  await tester.enterText(field('Oggetto'), 'Saluti');
  await settle(tester);
  await tapOn(tester, row('m1'));
  await press(tester, LogicalKeyboardKey.keyB);
  await tapOn(tester, find.text('Scegli data…'));
  expect(find.byType(DatePickerDialog), findsOneWidget);
}

void main() {
  onMac('the form of a Regola covers the bar; closed, the sheet and the bar are there', (tester) async {
    await _ruleForm(tester);
    expect(bar.hitTestable(), findsNothing);
    await press(tester, LogicalKeyboardKey.escape);
    expect(find.byType(RulePageView), findsNothing);
    expect(find.byKey(const ValueKey('triage-rule-sentence')), findsOneWidget);
    await press(tester, LogicalKeyboardKey.escape);
    expect(bar.hitTestable(), findsOneWidget);
    expect(find.byType(TriageScreen), findsOneWidget);
  });

  onMac('the form of a Regola goes with the Sessione, and its sheet too', (tester) async {
    await _ruleForm(tester);
    openConversation('a1', 't');
    await settle(tester);
    expect(find.byType(TriageScreen), findsNothing);
    expect(find.byType(RulePageView), findsNothing);
    expect(find.byKey(const ValueKey('triage-rule-sentence')), findsNothing);
    expect(bar.hitTestable(), findsOneWidget);
    await tapOn(tester, command('Ripristina'));
    expect(fieldText(tester, 'Oggetto'), 'Saluti');
  });

  onMac('the pickers of a day and of a time cover the panel; closed, it is as it was', (tester) async {
    await _pickDay(tester);
    expect(editor.hitTestable(), findsNothing);
    await tapOn(tester, find.text('OK'));
    expect(find.byType(TimePickerDialog), findsOneWidget);
    expect(editor.hitTestable(), findsNothing);
    await press(tester, LogicalKeyboardKey.escape);
    expect(find.byType(TimePickerDialog), findsNothing);
    expect(editor.hitTestable(), findsOneWidget);
    openInPanel();
  });

  for (final (what, next, picker) in <(String, bool, Type)>[
    ('day', false, DatePickerDialog),
    ('time', true, TimePickerDialog),
  ]) {
    onMac('the picker of a $what goes with its page', (tester) async {
      await _pickDay(tester);
      if (next) await tapOn(tester, find.text('OK'));
      expect(find.byType(picker), findsOneWidget);
      openConversation('a1', 'o');
      await settle(tester);
      expect(find.byType(SearchScreen), findsNothing);
      expect(find.byType(picker), findsNothing);
      expect(editor.hitTestable(), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }
}
