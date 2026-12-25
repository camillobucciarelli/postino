// The Regole of an Outlook Account in the app (#445): the permission, what differs from Gmail in the list and the form.
import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:postino/core/domain/account.dart';
import 'package:postino/core/domain/result.dart';
import 'package:postino/core/domain/rules/mail_rule.dart';
import 'package:postino/core/domain/rules/rule_content.dart';
import 'package:postino/core/domain/rules/rule_trait.dart';
import 'package:postino/design_system/design_system.dart';

import '../../support/fake_rules_backend.dart';
import '../../support/harness.dart';
import '../../support/rules_app.dart';

Future<({Harness h, FakeRulesBackend backend})> _open(
  WidgetTester tester, {
  Size size = const Size(1200, 1600),
  double text = 1,
  void Function(Harness h, FakeRulesBackend backend)? before,
}) => openRules(
  tester,
  size: size,
  text: text,
  kind: ProviderKind.microsoft,
  before: (h, b) {
    b.rules[0] = MailRule.of('f1', RuleContent(from: '@acme.com', labelId: 'Label_12'));
    before?.call(h, b);
  },
);

void _withoutPermission(Harness h, FakeRulesBackend b) => b.readable = () => h.microsoft.runs > 0;

void main() {
  testWidgets('without the permission the page explains it, and «Consenti» brings the list', (tester) async {
    final t = await _open(tester, before: _withoutPermission);
    expect(ruleKey('rules-consent'), findsOneWidget);
    expect(ruleKey('rules-failed'), findsNothing);
    expect(tester.widget<PostinoButton>(ruleKey('rule-new')).onPressed, isNull);
    expect(t.h.microsoft.runs, 0);
    await tapRule(tester, find.text('Consenti'));
    expect(t.h.microsoft.runs, 1);
    expect(ruleKey('rules-consent'), findsNothing);
    expect(ruleKey('rule-f1'), findsOneWidget);
    expect(tester.widget<PostinoButton>(ruleKey('rule-new')).onPressed, isNotNull);
  });

  testWidgets('a consent refused leaves the page as it was; an administrator is said', (tester) async {
    final t = await _open(tester, before: _withoutPermission);
    t.h.microsoft.failure = const CancelledFailure();
    await tapRule(tester, find.text('Consenti'));
    expect(find.textContaining('Outlook chiede un permesso'), findsOneWidget);
    t.h.microsoft.failure = const AdminConsentFailure();
    await tapRule(tester, find.text('Consenti'));
    expect(find.textContaining("Chiedi all'amministratore"), findsOneWidget);
    expect(find.text('Consenti'), findsOneWidget);
  });

  testWidgets('one turned off is among those of Outlook, and says it', (tester) async {
    await _open(
      tester,
      before: (_, b) => b.rules.add(
        const MailRule(
          id: 'off',
          conditions: [RuleTrait(RuleTraitKind.from, 'c@d.it')],
          actions: [RuleTrait(RuleTraitKind.markRead)],
          editable: false,
          enabled: false,
        ),
      ),
    );
    expect(find.text('MODIFICABILI SOLO IN OUTLOOK'), findsOneWidget);
    expect(find.text('Disattivata · Segna come letto'), findsOneWidget);
    expect(find.textContaining('Gmail'), findsNothing);
  });

  testWidgets('the Etichetta, a folder, and Archivia exclude each other, and the Stella says when it comes', (
    tester,
  ) async {
    final t = await _open(tester);
    await tapRule(tester, ruleKey('rule-f1'));
    PostinoSwitchRow archive() => tester.widget(ruleKey('rule-archive'));
    expect(archive().onChanged, isNull);
    expect(find.textContaining("Su Outlook l'Etichetta è una cartella"), findsOneWidget);
    expect(find.textContaining('La mette Postino quando sincronizza'), findsOneWidget);
    await tapRule(tester, ruleKey('rule-label'));
    expect(ruleKey('rule-label-Label_12'), findsOneWidget);
    await tapRule(tester, ruleKey('rule-label-none'));
    await tapRule(tester, ruleKey('rule-archive'));
    expect(tester.widget<PostinoSettingsItem>(ruleKey('rule-label')).onTap, isNull);
    await tapRule(tester, ruleKey('rule-save'));
    expect(t.backend.log, ['update f1']);
    expect(t.backend.rules.first.content, RuleContent(from: '@acme.com', archive: true));
  });

  testWidgets('a new one is warned about an active one that stops the others; an edit is not', (tester) async {
    await _open(
      tester,
      before: (_, b) => b.rules.add(MailRule.of('s', RuleContent(to: 'a@b.it', star: true), stops: true)),
    );
    await tapRule(tester, ruleKey('rule-new'));
    expect(ruleKey('rule-stops'), findsOneWidget);
    await pressEsc(tester);
    await tapRule(tester, ruleKey('rule-f1'));
    expect(ruleKey('rule-stops'), findsNothing);
  });

  testWidgets('at 200% on a phone, page and form fit', (tester) async {
    await _open(tester, size: const Size(360, 700), text: 2, before: _withoutPermission);
    await tapRule(tester, find.text('Consenti'));
    await tapRule(tester, ruleKey('rule-f1'));
    await tapRule(tester, ruleKey('rule-star'));
    expect(tester.takeException(), isNull);
  });

  testWidgets('«Consenti» asks once while the browser is open', (tester) async {
    final t = await _open(tester, before: _withoutPermission);
    final gate = Completer<void>();
    t.h.microsoft.gate = gate.future;
    await tester.tap(find.text('Consenti'));
    await tester.pump();
    expect(tester.widget<PostinoBanner>(ruleKey('rules-consent')).onAction, isNull);
    gate.complete();
    await tester.pumpAndSettle();
    expect(ruleKey('rule-f1'), findsOneWidget);
  });

  testWidgets('left during the consent and opened again, the page follows it', (tester) async {
    final t = await _open(tester, before: _withoutPermission);
    final gate = Completer<void>();
    t.h.microsoft.gate = gate.future;
    await tester.tap(find.text('Consenti'));
    await tester.pump();
    await pressEsc(tester);
    await tapRule(tester, ruleKey('settings-rules-a1'));
    // A browser closed without an answer: it can be opened again.
    expect(tester.widget<PostinoBanner>(ruleKey('rules-consent')).onAction, isNotNull);
    gate.complete();
    await tester.pumpAndSettle();
    expect(t.h.microsoft.runs, 1);
    expect(ruleKey('rules-consent'), findsNothing);
    expect(tester.widget<PostinoButton>(ruleKey('rule-new')).onPressed, isNotNull);
  });

  testWidgets('a domain without its «@» is the same Regola', (tester) async {
    final t = await _open(tester);
    await tapRule(tester, ruleKey('rule-new'));
    await writeRule(tester, 'rule-from', 'ACME.com');
    await tapRule(tester, ruleKey('rule-label'));
    await tapRule(tester, ruleKey('rule-label-Label_12'));
    await tapRule(tester, ruleKey('rule-save'));
    expect(find.textContaining('Regola uguale'), findsOneWidget);
    expect(t.backend.log, isEmpty);
  });

  testWidgets('«Consenti» works from the keyboard; the text of the organization fits at 200%', (tester) async {
    final t = await _open(tester, size: const Size(360, 700), text: 2, before: _withoutPermission);
    t.h.microsoft.failure = const OrganizationPolicyFailure();
    bool onIt() => Focus.of(tester.element(find.text('Consenti'))).hasPrimaryFocus;
    for (var i = 0; i < 10 && !onIt(); i++) {
      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      await tester.pumpAndSettle();
    }
    expect(onIt(), isTrue);
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await tester.pumpAndSettle();
    expect(t.h.microsoft.lastLoginHint, 'a1@example.com');
    expect(tester.widget<PostinoBanner>(ruleKey('rules-consent')).tone, PostinoBannerTone.warning);
    expect(tester.takeException(), isNull);
  });
}
