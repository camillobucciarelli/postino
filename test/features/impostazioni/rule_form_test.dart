// The form of a Regola in its own page (#444): what it refuses, the mail already there, leaving it.
import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:postino/app/route_paths.dart';
import 'package:postino/core/domain/result.dart';
import 'package:postino/core/domain/rules/mail_rule.dart';
import 'package:postino/core/domain/rules/rule_content.dart';
import 'package:postino/design_system/design_system.dart';
import 'package:postino/main.dart';
import 'package:routefly/routefly.dart';

import '../../support/fake_rules_backend.dart';
import '../../support/rules_app.dart';

/// Frames without waiting for the spinner, which never settles.
Future<void> _settle(WidgetTester tester) async {
  for (var i = 0; i < 10; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}

void main() {
  testWidgets('a new Regola goes to the Provider and back to the list; the consent comes only at the save', (
    tester,
  ) async {
    final t = await openRules(tester, before: (h, b) => b.granted = () => h.consent.runs > 0);
    await tapRule(tester, ruleKey('rule-new'));
    expect(ruleKey('rule-delete'), findsNothing);
    await writeRule(tester, 'rule-from', 'ada@acme.com');
    await tapRule(tester, ruleKey('rule-star'));
    expect(t.h.consent.runs, 0);
    await tapRule(tester, ruleKey('rule-save'));
    expect(t.h.consent.runs, 1);
    expect(t.backend.rules.last.content, RuleContent(from: 'ada@acme.com', star: true));
    expect(find.text('Da: ada@acme.com'), findsOneWidget);
    expect(ruleKey('rule-new'), findsOneWidget);
  });

  testWidgets('a consent refused leaves the form as filled in', (tester) async {
    final t = await openRules(
      tester,
      before: (h, b) {
        b.granted = () => false;
        h.consent.failure = const RulesScopeFailure();
      },
    );
    await tapRule(tester, ruleKey('rule-new'));
    await writeRule(tester, 'rule-subject', 'fattura');
    await tapRule(tester, ruleKey('rule-archive'));
    await tapRule(tester, ruleKey('rule-save'));
    expect(ruleKey('rule-error'), findsOneWidget);
    expect(find.text('fattura'), findsOneWidget);
    expect(tester.widget<PostinoSwitchRow>(ruleKey('rule-archive')).value, isTrue);
    expect(t.backend.log, isEmpty);
  });

  testWidgets('what is missing or wrong is said, and nothing is written', (tester) async {
    final t = await openRules(tester);
    await tapRule(tester, ruleKey('rule-new'));
    await tapRule(tester, ruleKey('rule-save'));
    expect(find.text('Compila almeno una condizione.'), findsNWidgets(2), reason: 'by the field and by «Salva»');
    expect(find.text("Scegli almeno un'Azione."), findsOneWidget);
    await writeRule(tester, 'rule-from', 'a@b.it, c@d.it');
    await writeRule(tester, 'rule-subject', 'a OR b');
    expect(find.text('Compila almeno una condizione.'), findsNothing);
    expect(find.text('Scrivi un solo indirizzo o dominio.'), findsOneWidget);
    expect(find.textContaining('niente virgolette'), findsOneWidget);
    expect(t.backend.log, isEmpty);
  });

  testWidgets('on a small screen what is missing is said where «Salva» is', (tester) async {
    await openRules(tester, size: const Size(360, 700));
    await tapRule(tester, ruleKey('rule-new'));
    await tapRule(tester, ruleKey('rule-star'));
    await tapRule(tester, ruleKey('rule-save'));
    final error = find.descendant(of: ruleKey('rule-error'), matching: find.text('Compila almeno una condizione.'));
    await tester.ensureVisible(ruleKey('rule-save'));
    await tester.pumpAndSettle();
    expect(error.hitTestable(), findsOneWidget);
  });

  testWidgets('a second Regola that says the same is refused', (tester) async {
    final t = await openRules(
      tester,
      before: (_, b) => b.rules.add(MailRule.of('f2', RuleContent(from: 'a@b.it', star: true))),
    );
    await tapRule(tester, ruleKey('rule-new'));
    await writeRule(tester, 'rule-from', 'a@b.it');
    await tapRule(tester, ruleKey('rule-star'));
    await tapRule(tester, ruleKey('rule-save'));
    expect(find.text("C'è già una Regola uguale."), findsOneWidget);
    expect(t.backend.log, isEmpty);
  });

  testWidgets('Elimina excludes the other Azioni', (tester) async {
    await openRules(tester);
    await tapRule(tester, ruleKey('rule-f1'));
    expect(tester.widget<PostinoSwitchRow>(ruleKey('rule-archive')).value, isTrue);
    await tapRule(tester, ruleKey('rule-trash'));
    final archive = tester.widget<PostinoSwitchRow>(ruleKey('rule-archive'));
    expect((archive.value, archive.onChanged), (false, null));
    expect(tester.widget<PostinoSettingsItem>(ruleKey('rule-label')).onTap, isNull);
  });

  testWidgets('the Etichetta is chosen from those of the Account', (tester) async {
    final t = await openRules(tester);
    await tapRule(tester, ruleKey('rule-f1'));
    await tapRule(tester, ruleKey('rule-label'));
    await tapRule(tester, ruleKey('rule-label-none'));
    await tapRule(tester, ruleKey('rule-save'));
    expect(t.backend.log, ['create new1', 'delete f1']);
    expect(t.backend.rules.last.content.labelId, isNull);
  });

  testWidgets('an edit whose old Regola stays shows both, with a warning', (tester) async {
    await openRules(tester, before: (_, b) => b.deleteFailure = const OfflineFailure());
    await tapRule(tester, ruleKey('rule-f1'));
    await tapRule(tester, ruleKey('rule-star'));
    await tapRule(tester, ruleKey('rule-save'));
    expect(ruleKey('rule-old-kept'), findsOneWidget);
    expect(ruleKey('rule-f1'), findsOneWidget);
    expect(ruleKey('rule-new1'), findsOneWidget);
  });

  testWidgets('a save that may have reached Gmail says it, and the list shows it on the way back', (tester) async {
    final t = await openRules(tester);
    t.backend
      ..loseCreateAnswer = true
      ..listFailure = const OfflineFailure();
    await tapRule(tester, ruleKey('rule-f1'));
    await tapRule(tester, ruleKey('rule-star'));
    await tapRule(tester, ruleKey('rule-save'));
    expect(find.textContaining('potrebbe essere già attiva'), findsOneWidget);
    t.backend.listFailure = null;
    await pressEsc(tester);
    await tester.tap(find.text('Scarta'));
    await tester.pumpAndSettle();
    expect(ruleKey('rule-new1'), findsOneWidget);
  });

  testWidgets('a Regola is deleted after a confirmation', (tester) async {
    final t = await openRules(tester);
    await tapRule(tester, ruleKey('rule-f1'));
    await tapRule(tester, ruleKey('rule-delete'));
    expect(t.backend.log, isEmpty);
    await tapRule(tester, find.widgetWithText(PostinoButton, 'Elimina'));
    expect(t.backend.log, ['delete f1']);
    expect(ruleKey('rule-f1'), findsNothing);
    expect(ruleKey('rule-new'), findsOneWidget);
  });

  group('leaving the form', () {
    testWidgets('unchanged, Esc goes to the list, then to the Impostazioni', (tester) async {
      await openRules(tester);
      await tapRule(tester, ruleKey('rule-f1'));
      await pressEsc(tester);
      expect(ruleKey('rule-new'), findsOneWidget);
      await pressEsc(tester);
      expect(ruleKey('settings-rules-a1'), findsOneWidget);
    });

    for (final (name, back) in <(String, Future<void> Function(WidgetTester))>[
      ('Esc', pressEsc),
      (
        "the system's Indietro",
        (tester) async {
          await tester.binding.handlePopRoute();
          await tester.pumpAndSettle();
        },
      ),
    ]) {
      testWidgets('changed, $name asks first', (tester) async {
        final t = await openRules(tester);
        await tapRule(tester, ruleKey('rule-f1'));
        await tapRule(tester, ruleKey('rule-star'));
        await back(tester);
        expect(find.text('Scartare le modifiche?'), findsOneWidget);
        await tapRule(tester, find.text('Continua a modificare'));
        expect(tester.widget<PostinoSwitchRow>(ruleKey('rule-star')).value, isTrue);
        await back(tester);
        await tapRule(tester, find.text('Scarta'));
        expect(ruleKey('rule-new'), findsOneWidget);
        expect(t.backend.log, isEmpty);
      });
    }
  });

  group('the mail already there', () {
    Future<FakeRulesBackend> ask(WidgetTester tester, {List<String> inbox = const ['m1', 'm2']}) async {
      final t = await openRules(tester, before: (_, b) => b.inbox = inbox);
      await tapRule(tester, ruleKey('rule-f1'));
      expect(tester.widget<PostinoSwitchRow>(ruleKey('rule-existing')).value, isFalse);
      await tapRule(tester, ruleKey('rule-existing'));
      await tapRule(tester, ruleKey('rule-star'));
      await tapRule(tester, ruleKey('rule-save'));
      return t.backend;
    }

    testWidgets('is counted and confirmed before anything is written', (tester) async {
      final backend = await ask(tester);
      expect(find.text('Applicare a 2 messaggi?'), findsOneWidget);
      expect(find.textContaining('Applica Etichetta Viaggi, archivia, Stella'), findsOneWidget);
      expect(backend.log, isEmpty);
      await tapRule(tester, ruleKey('rule-apply-all'));
      expect(backend.log, ['create new1', 'delete f1']);
      expect(backend.applied, ['m1', 'm2']);
    });

    testWidgets('«Solo i nuovi» saves and leaves it alone', (tester) async {
      final backend = await ask(tester);
      await tapRule(tester, ruleKey('rule-apply-new'));
      expect(backend.log, ['create new1', 'delete f1']);
      expect(backend.applied, isEmpty);
    });

    testWidgets('Esc goes back to the form, with nothing written', (tester) async {
      final backend = await ask(tester);
      await pressEsc(tester);
      expect(ruleKey('rule-save'), findsOneWidget);
      expect(tester.widget<PostinoButton>(ruleKey('rule-save')).onPressed, isNotNull);
      expect(backend.log, isEmpty);
    });

    testWidgets('with no message to touch, nothing is asked', (tester) async {
      final backend = await ask(tester, inbox: const []);
      expect(backend.log, ['create new1', 'delete f1']);
      expect(ruleKey('rule-new'), findsOneWidget);
    });

    testWidgets('where Gmail refuses the change to the mail, the Regola stays and the list says it', (tester) async {
      final backend = await ask(tester);
      backend.applyFailure = const RejectedFailure('no');
      await tapRule(tester, ruleKey('rule-apply-all'));
      expect(backend.log, ['create new1', 'delete f1']);
      expect(ruleKey('rule-mail-failed'), findsOneWidget);
    });
  });

  testWidgets('from the keyboard: Tab reaches a switch, Space turns it on', (tester) async {
    await openRules(tester);
    await tapRule(tester, ruleKey('rule-new'));
    await writeRule(tester, 'rule-subject', 'fattura');
    await tester.sendKeyEvent(LogicalKeyboardKey.tab);
    await tester.sendKeyEvent(LogicalKeyboardKey.space);
    await tester.pumpAndSettle();
    expect(tester.widget<PostinoSwitchRow>(ruleKey('rule-attachment')).value, isTrue);
  });

  for (final size in const [Size(360, 700), Size(1200, 900)]) {
    testWidgets('at 200% on ${size.width.round()} px nothing overflows', (tester) async {
      await openRules(tester, size: size, text: 2, before: (_, b) => b.inbox = const ['m1']);
      await tapRule(tester, ruleKey('rule-f1'));
      // The title: the description is selectable text, so a tap there selects.
      await tapRule(tester, find.text('Applica anche alla posta in arrivo'));
      await tapRule(tester, ruleKey('rule-save'));
      expect(find.text('Applicare a 1 messaggio?'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('a Regola chosen an Etichetta applies that one', (tester) async {
    final t = await openRules(tester);
    await tapRule(tester, ruleKey('rule-new'));
    await writeRule(tester, 'rule-subject', 'volo');
    await tapRule(tester, ruleKey('rule-label'));
    await tapRule(tester, ruleKey('rule-label-Label_12'));
    await tapRule(tester, ruleKey('rule-save'));
    expect(t.backend.rules.last.content.labelId, 'Label_12');
  });

  testWidgets('a deletion refused stays in the form, and says why', (tester) async {
    await openRules(tester, before: (_, b) => b.deleteFailure = const RejectedFailure('no'));
    await tapRule(tester, ruleKey('rule-f1'));
    await tapRule(tester, ruleKey('rule-delete'));
    await tapRule(tester, find.widgetWithText(PostinoButton, 'Elimina'));
    expect(ruleKey('rule-error'), findsOneWidget);
    expect(ruleKey('rule-save'), findsOneWidget);
  });

  testWidgets('a Regola gone in the meantime says so', (tester) async {
    await openRules(tester);
    unawaited(Routefly.push<void>(rulePath('a1', 'gone')));
    await tester.pumpAndSettle();
    expect(find.text("Questa Regola non c'è più."), findsOneWidget);
  });

  group('leaving while it works', () {
    Future<(FakeRulesBackend, Completer<void>)> saving(WidgetTester tester) async {
      final t = await openRules(tester);
      final gate = Completer<void>();
      t.backend.writeGate = gate.future;
      await tapRule(tester, ruleKey('rule-f1'));
      await tapRule(tester, ruleKey('rule-star'));
      await tester.ensureVisible(ruleKey('rule-save'));
      await tester.tap(ruleKey('rule-save'));
      await _settle(tester);
      expect(ruleKey('rule-busy'), findsOneWidget);
      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await _settle(tester);
      expect(find.text('Scartare le modifiche?'), findsNothing);
      expect(ruleKey('rule-writing'), findsOneWidget);
      return (t.backend, gate);
    }

    testWidgets('the save goes on, and the list says that the old Regola stays', (tester) async {
      final (backend, gate) = await saving(tester);
      backend.deleteFailure = const OfflineFailure();
      gate.complete();
      await tester.pumpAndSettle();
      expect(ruleKey('rule-writing'), findsNothing);
      expect(ruleKey('rule-old-kept'), findsOneWidget);
      expect(ruleKey('rule-new'), findsOneWidget);
    });

    testWidgets('nothing in the form can be changed or opened meanwhile', (tester) async {
      final t = await openRules(tester);
      final gate = Completer<void>();
      t.backend.writeGate = gate.future;
      await tapRule(tester, ruleKey('rule-f1'));
      await tapRule(tester, ruleKey('rule-star'));
      await tester.ensureVisible(ruleKey('rule-save'));
      await tester.tap(ruleKey('rule-save'));
      await _settle(tester);
      await tester.tap(ruleKey('rule-label'), warnIfMissed: false);
      await tester.tap(ruleKey('rule-read'), warnIfMissed: false);
      await _settle(tester);
      expect(ruleKey('rule-label-none'), findsNothing);
      expect(tester.widget<PostinoSwitchRow>(ruleKey('rule-read')).value, isFalse);
      gate.complete();
      await tester.pumpAndSettle();
      expect(ruleKey('rule-new'), findsOneWidget);
    });

    testWidgets('the save ending while the page goes away closes nothing else', (tester) async {
      final t = await openRules(tester);
      final gate = Completer<void>();
      t.backend.writeGate = gate.future;
      await tapRule(tester, ruleKey('rule-f1'));
      await tapRule(tester, ruleKey('rule-star'));
      await tester.ensureVisible(ruleKey('rule-save'));
      await tester.tap(ruleKey('rule-save'));
      await _settle(tester);
      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await tester.pump(const Duration(milliseconds: 30));
      gate.complete();
      await tester.pumpAndSettle();
      expect(ruleKey('rule-new'), findsOneWidget);
      expect(ruleKey('rule-new1'), findsOneWidget);
    });

    testWidgets('no Regola opens until it ends', (tester) async {
      final (_, gate) = await saving(tester);
      expect(tester.widget<PostinoSettingsItem>(ruleKey('rule-f1')).onTap, isNull);
      expect(tester.widget<PostinoButton>(ruleKey('rule-new')).onPressed, isNull);
      gate.complete();
      await tester.pumpAndSettle();
      expect(tester.widget<PostinoSettingsItem>(ruleKey('rule-new1')).onTap, isNotNull);
      expect(tester.widget<PostinoButton>(ruleKey('rule-new')).onPressed, isNotNull);
    });

    testWidgets('a save that fails after the list is left too is said once, when it is opened again', (tester) async {
      final (backend, gate) = await saving(tester);
      backend.createFailure = const RejectedFailure('no');
      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await _settle(tester);
      expect(ruleKey('rule-new'), findsNothing);
      gate.complete();
      await tester.pumpAndSettle();
      await tapRule(tester, ruleKey('settings-rules-a1'));
      expect(ruleKey('rule-write-failed'), findsOneWidget);
      await pressEsc(tester);
      await tapRule(tester, ruleKey('settings-rules-a1'));
      expect(ruleKey('rule-write-failed'), findsNothing);
    });

    testWidgets('form and list gone together, the next list says how it went', (tester) async {
      final t = await openRules(tester);
      final gate = Completer<void>();
      t.backend
        ..writeGate = gate.future
        ..createFailure = const RejectedFailure('no');
      await tapRule(tester, ruleKey('rule-f1'));
      await tapRule(tester, ruleKey('rule-star'));
      await tester.ensureVisible(ruleKey('rule-save'));
      await tester.tap(ruleKey('rule-save'));
      await _settle(tester);
      unawaited(Routefly.navigate(routePaths.posta.path));
      await _settle(tester);
      gate.complete();
      await tester.pumpAndSettle();
      unawaited(Routefly.push<void>(routePaths.impostazioni.path));
      await tester.pumpAndSettle();
      await tapRule(tester, ruleKey('settings-rules-a1'));
      expect(ruleKey('rule-write-failed'), findsOneWidget);
    });

    testWidgets('a save refused is said in the list', (tester) async {
      final (backend, gate) = await saving(tester);
      backend.createFailure = const RejectedFailure('no');
      gate.complete();
      await tester.pumpAndSettle();
      expect(ruleKey('rule-write-failed'), findsOneWidget);
      expect(backend.log, isEmpty);
    });

    testWidgets('during the count nothing is saved, and the changes are asked about', (tester) async {
      final gate = Completer<void>();
      final t = await openRules(
        tester,
        before: (_, b) => b
          ..inbox = ['m1']
          ..matchingGate = gate.future,
      );
      await tapRule(tester, ruleKey('rule-f1'));
      await tapRule(tester, ruleKey('rule-existing'));
      await tester.ensureVisible(ruleKey('rule-save'));
      await tester.tap(ruleKey('rule-save'));
      await _settle(tester);
      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await _settle(tester);
      expect(find.text('Scartare le modifiche?'), findsOneWidget);
      gate.complete();
      await tester.pumpAndSettle();
      expect(find.textContaining('Applicare a'), findsNothing);
      await tapRule(tester, find.text('Continua a modificare'));
      expect(tester.widget<PostinoButton>(ruleKey('rule-save')).onPressed, isNotNull);
      expect(t.backend.log, isEmpty);
    });
  });
}
