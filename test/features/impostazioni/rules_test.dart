// Impostazioni › Account › Regole (#444): the list, the form in its own page, the mail already there, offline.
import 'dart:async';

// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:postino/core/domain/account.dart';
import 'package:postino/core/domain/result.dart';
import 'package:postino/core/domain/rules/mail_rule.dart';
import 'package:postino/core/domain/rules/rule_content.dart';
import 'package:postino/core/domain/rules/rule_trait.dart';
import 'package:postino/core/domain/rules/rules_backend.dart';
import 'package:postino/design_system/design_system.dart';
import 'package:postino/i18n/strings.g.dart';
import 'package:postino/main.dart';
import 'package:routefly/routefly.dart';

import '../../support/fake_mail_provider.dart';
import '../../support/fake_rules_backend.dart';
import '../../support/harness.dart';

final _mine = MailRule.of('f1', RuleContent(from: '@acme.com', hasAttachment: true, labelId: 'Label_12', archive: true));
const _web = MailRule(
  id: 'w1',
  conditions: [RuleTrait(RuleTraitKind.words, 'a OR b')],
  actions: [RuleTrait(RuleTraitKind.forward, 'z@z.it')],
  editable: false,
);

Finder _key(String key) => find.byKey(ValueKey(key));

Future<({Harness h, FakeRulesBackend backend})> _open(
  WidgetTester tester, {
  Size size = const Size(1200, 1600),
  double text = 1,
  void Function(Harness h, FakeRulesBackend backend)? before,
}) async {
  tester.view
    ..physicalSize = size
    ..devicePixelRatio = 1;
  tester.platformDispatcher.textScaleFactorTestValue = text;
  addTearDown(tester.view.reset);
  addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
  final h = await Harness.create();
  final provider = await h.addAccount('a1');
  provider.deliver(msg('x', subject: 'Una email'));
  await h.addAccount('b1', provider: ProviderKind.imap);
  h.consent.address = 'a1@example.com';
  final backend = FakeRulesBackend([_mine, _web]);
  getIt.registerSingleton<RulesBackend>(backend, instanceName: 'a1');
  before?.call(h, backend);
  LocaleSettings.setLocaleSync(AppLocale.it);
  await tester.pumpWidget(TranslationProvider(child: const PostinoApp()));
  unawaited(Routefly.navigate(routePaths.posta.path));
  await tester.pumpAndSettle();
  unawaited(Routefly.push<void>(routePaths.impostazioni.path));
  await tester.pumpAndSettle();
  await _tap(tester, _key('settings-rules-a1'));
  return (h: h, backend: backend);
}

Future<void> _tap(WidgetTester tester, Finder finder) async {
  if (finder.evaluate().isEmpty) {
    await tester.scrollUntilVisible(
      finder,
      200,
      scrollable: find.descendant(of: find.byType(PostinoSettingsPage).last, matching: find.byType(Scrollable)).first,
    );
  }
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

Future<void> _write(WidgetTester tester, String key, String text) async {
  await tester.enterText(find.descendant(of: _key(key), matching: find.byType(EditableText)), text);
  await tester.pumpAndSettle();
}

Future<void> _esc(WidgetTester tester) async {
  await tester.sendKeyEvent(LogicalKeyboardKey.escape);
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('only the Accounts whose Provider has Regole show them', (tester) async {
    await _open(tester);
    await _esc(tester);
    expect(_key('settings-rules-a1'), findsOneWidget);
    expect(_key('settings-auto-labels-b1'), findsOneWidget);
    expect(_key('settings-rules-b1'), findsNothing);
  });

  testWidgets('the list says each Regola, and opens on the web those Postino cannot express', (tester) async {
    final t = await _open(tester);
    expect(find.text('Da: @acme.com · ha allegato'), findsOneWidget);
    expect(find.text('Applica Etichetta Viaggi, archivia'), findsOneWidget);
    expect(find.text('MODIFICABILI SOLO IN GMAIL'), findsOneWidget);
    await _tap(tester, _key('rule-w1'));
    expect(t.h.links.opened.single.toString(), contains('mail.google.com'));
    expect(t.h.links.opened.single.fragment, 'settings/filters');
    expect(_key('rule-save'), findsNothing);
    expect(t.h.consent.runs, 0);
  });

  testWidgets('a new Regola goes to the Provider and back to the list; the consent comes only at the save', (
    tester,
  ) async {
    final t = await _open(tester, before: (h, b) => b.granted = () => h.consent.runs > 0);
    await _tap(tester, _key('rule-new'));
    expect(_key('rule-delete'), findsNothing);
    await _write(tester, 'rule-from', 'ada@acme.com');
    await _tap(tester, _key('rule-star'));
    expect(t.h.consent.runs, 0);
    await _tap(tester, _key('rule-save'));
    expect(t.h.consent.runs, 1);
    expect(t.backend.rules.last.content, RuleContent(from: 'ada@acme.com', star: true));
    expect(find.text('Da: ada@acme.com'), findsOneWidget);
    expect(_key('rule-new'), findsOneWidget);
  });

  testWidgets('a consent refused leaves the form as filled in', (tester) async {
    final t = await _open(
      tester,
      before: (h, b) {
        b.granted = () => false;
        h.consent.failure = const RulesScopeFailure();
      },
    );
    await _tap(tester, _key('rule-new'));
    await _write(tester, 'rule-subject', 'fattura');
    await _tap(tester, _key('rule-archive'));
    await _tap(tester, _key('rule-save'));
    expect(_key('rule-error'), findsOneWidget);
    expect(find.text('fattura'), findsOneWidget);
    expect(tester.widget<PostinoSwitchRow>(_key('rule-archive')).value, isTrue);
    expect(t.backend.log, isEmpty);
  });

  testWidgets('what is missing or wrong is said, and nothing is written', (tester) async {
    final t = await _open(tester);
    await _tap(tester, _key('rule-new'));
    await _tap(tester, _key('rule-save'));
    expect(find.text('Compila almeno una condizione.'), findsOneWidget);
    expect(find.text("Scegli almeno un'Azione."), findsOneWidget);
    await _write(tester, 'rule-from', 'a@b.it, c@d.it');
    await _write(tester, 'rule-subject', 'a OR b');
    expect(find.text('Compila almeno una condizione.'), findsNothing);
    expect(find.text('Scrivi un solo indirizzo o dominio.'), findsOneWidget);
    expect(find.textContaining('niente virgolette'), findsOneWidget);
    expect(t.backend.log, isEmpty);
  });

  testWidgets('a second Regola that says the same is refused', (tester) async {
    final t = await _open(
      tester,
      before: (_, b) => b.rules.add(MailRule.of('f2', RuleContent(from: 'a@b.it', star: true))),
    );
    await _tap(tester, _key('rule-new'));
    await _write(tester, 'rule-from', 'a@b.it');
    await _tap(tester, _key('rule-star'));
    await _tap(tester, _key('rule-save'));
    expect(find.text("C'è già una Regola uguale."), findsOneWidget);
    expect(t.backend.log, isEmpty);
  });

  testWidgets('Elimina excludes the other Azioni', (tester) async {
    await _open(tester);
    await _tap(tester, _key('rule-f1'));
    expect(tester.widget<PostinoSwitchRow>(_key('rule-archive')).value, isTrue);
    await _tap(tester, _key('rule-trash'));
    final archive = tester.widget<PostinoSwitchRow>(_key('rule-archive'));
    expect((archive.value, archive.onChanged), (false, null));
    expect(tester.widget<PostinoSettingsItem>(_key('rule-label')).onTap, isNull);
  });

  testWidgets('the Etichetta is chosen from those of the Account', (tester) async {
    final t = await _open(tester);
    await _tap(tester, _key('rule-f1'));
    await _tap(tester, _key('rule-label'));
    await _tap(tester, _key('rule-label-none'));
    await _tap(tester, _key('rule-save'));
    expect(t.backend.log, ['create new1', 'delete f1']);
    expect(t.backend.rules.last.content.labelId, isNull);
  });

  testWidgets('an edit whose old Regola stays shows both, with a warning', (tester) async {
    await _open(tester, before: (_, b) => b.deleteFailure = const OfflineFailure());
    await _tap(tester, _key('rule-f1'));
    await _tap(tester, _key('rule-star'));
    await _tap(tester, _key('rule-save'));
    expect(_key('rule-old-kept'), findsOneWidget);
    expect(_key('rule-f1'), findsOneWidget);
    expect(_key('rule-new1'), findsOneWidget);
  });

  testWidgets('a Regola is deleted after a confirmation', (tester) async {
    final t = await _open(tester);
    await _tap(tester, _key('rule-f1'));
    await _tap(tester, _key('rule-delete'));
    expect(t.backend.log, isEmpty);
    await _tap(tester, find.widgetWithText(PostinoButton, 'Elimina'));
    expect(t.backend.log, ['delete f1']);
    expect(_key('rule-f1'), findsNothing);
    expect(_key('rule-new'), findsOneWidget);
  });

  group('leaving the form', () {
    testWidgets('unchanged, Esc goes to the list, then to the Impostazioni', (tester) async {
      await _open(tester);
      await _tap(tester, _key('rule-f1'));
      await _esc(tester);
      expect(_key('rule-new'), findsOneWidget);
      await _esc(tester);
      expect(_key('settings-rules-a1'), findsOneWidget);
    });

    for (final (name, back) in <(String, Future<void> Function(WidgetTester))>[
      ('Esc', _esc),
      (
        "the system's Indietro",
        (tester) async {
          await tester.binding.handlePopRoute();
          await tester.pumpAndSettle();
        },
      ),
    ]) {
      testWidgets('changed, $name asks first', (tester) async {
        final t = await _open(tester);
        await _tap(tester, _key('rule-f1'));
        await _tap(tester, _key('rule-star'));
        await back(tester);
        expect(find.text('Scartare le modifiche?'), findsOneWidget);
        await _tap(tester, find.text('Continua a modificare'));
        expect(tester.widget<PostinoSwitchRow>(_key('rule-star')).value, isTrue);
        await back(tester);
        await _tap(tester, find.text('Scarta'));
        expect(_key('rule-new'), findsOneWidget);
        expect(t.backend.log, isEmpty);
      });
    }
  });

  group('the mail already there', () {
    Future<FakeRulesBackend> ask(WidgetTester tester, {List<String> inbox = const ['m1', 'm2']}) async {
      final t = await _open(tester, before: (_, b) => b.inbox = inbox);
      await _tap(tester, _key('rule-f1'));
      expect(tester.widget<PostinoSwitchRow>(_key('rule-existing')).value, isFalse);
      await _tap(tester, _key('rule-existing'));
      await _tap(tester, _key('rule-star'));
      await _tap(tester, _key('rule-save'));
      return t.backend;
    }

    testWidgets('is counted and confirmed before anything is written', (tester) async {
      final backend = await ask(tester);
      expect(find.text('Applicare a 2 messaggi?'), findsOneWidget);
      expect(find.textContaining('Applica Etichetta Viaggi, archivia, Stella'), findsOneWidget);
      expect(backend.log, isEmpty);
      await _tap(tester, _key('rule-apply-all'));
      expect(backend.log, ['create new1', 'delete f1']);
      expect(backend.applied, ['m1', 'm2']);
    });

    testWidgets('«Solo i nuovi» saves and leaves it alone', (tester) async {
      final backend = await ask(tester);
      await _tap(tester, _key('rule-apply-new'));
      expect(backend.log, ['create new1', 'delete f1']);
      expect(backend.applied, isEmpty);
    });

    testWidgets('Esc goes back to the form, with nothing written', (tester) async {
      final backend = await ask(tester);
      await _esc(tester);
      expect(_key('rule-save'), findsOneWidget);
      expect(tester.widget<PostinoButton>(_key('rule-save')).onPressed, isNotNull);
      expect(backend.log, isEmpty);
    });

    testWidgets('with no message to touch, nothing is asked', (tester) async {
      final backend = await ask(tester, inbox: const []);
      expect(backend.log, ['create new1', 'delete f1']);
      expect(_key('rule-new'), findsOneWidget);
    });
  });

  testWidgets('offline the latest list is read-only; back online it can be changed', (tester) async {
    final t = await _open(tester);
    t.backend.listFailure = const OfflineFailure();
    t.h.connectivity.online = false;
    await tester.pumpAndSettle();
    expect(_key('rules-offline'), findsOneWidget);
    expect(_key('rule-f1'), findsOneWidget);
    expect(tester.widget<PostinoSettingsItem>(_key('rule-f1')).onTap, isNull);
    expect(tester.widget<PostinoButton>(_key('rule-new')).onPressed, isNull);
    t.backend.listFailure = null;
    t.h.connectivity.online = true;
    await tester.pumpAndSettle();
    expect(_key('rules-offline'), findsNothing);
    expect(tester.widget<PostinoSettingsItem>(_key('rule-f1')).onTap, isNotNull);
  });

  testWidgets('the screen reader hears the Regole as buttons, and those of the web as such', (tester) async {
    final semantics = tester.ensureSemantics();
    await _open(tester);
    expect(
      tester.getSemantics(_key('rule-f1')),
      isSemantics(isButton: true, label: 'Da: @acme.com · ha allegato\nApplica Etichetta Viaggi, archivia'),
    );
    expect(
      tester.getSemantics(_key('rule-w1')),
      isSemantics(isButton: true, hint: 'Modificabile solo in Gmail: si apre nel browser'),
    );
    semantics.dispose();
  });

  testWidgets('from the keyboard: Tab reaches a switch, Space turns it on', (tester) async {
    await _open(tester);
    await _tap(tester, _key('rule-new'));
    await _write(tester, 'rule-subject', 'fattura');
    await tester.sendKeyEvent(LogicalKeyboardKey.tab);
    await tester.sendKeyEvent(LogicalKeyboardKey.space);
    await tester.pumpAndSettle();
    expect(tester.widget<PostinoSwitchRow>(_key('rule-attachment')).value, isTrue);
  });

  for (final size in const [Size(360, 700), Size(1200, 900)]) {
    testWidgets('at 200% on ${size.width.round()} px nothing overflows', (tester) async {
      await _open(tester, size: size, text: 2, before: (_, b) => b.inbox = const ['m1']);
      await _tap(tester, _key('rule-f1'));
      // The title: the description is selectable text, so a tap there selects.
      await _tap(tester, find.text('Applica anche alla posta in arrivo'));
      await _tap(tester, _key('rule-save'));
      expect(find.text('Applicare a 1 messaggio?'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }
}
