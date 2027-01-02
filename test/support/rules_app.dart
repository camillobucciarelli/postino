// The app open on Impostazioni › Account › Regole (#444), with a FakeRulesBackend.
import 'dart:async';

// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:postino/core/domain/account.dart';
import 'package:postino/core/domain/message.dart';
import 'package:postino/core/domain/rules/mail_rule.dart';
import 'package:postino/core/domain/rules/rule_content.dart';
import 'package:postino/core/domain/rules/rule_trait.dart';
import 'package:postino/core/domain/rules/rules_backend.dart';
import 'package:postino/design_system/design_system.dart';
import 'package:postino/i18n/strings.g.dart';
import 'package:postino/main.dart';
import 'package:routefly/routefly.dart';

import 'fake_mail_provider.dart';
import 'fake_rules_backend.dart';
import 'fake_sieve_rules.dart';
import 'harness.dart';

final mineRule = MailRule.of(
  'f1',
  RuleContent(from: '@acme.com', hasAttachment: true, labelId: 'Label_12', archive: true),
);
const webRule = MailRule(
  id: 'w1',
  conditions: [RuleTrait(RuleTraitKind.words, 'a OR b')],
  actions: [RuleTrait(RuleTraitKind.forward, 'z@z.it')],
  editable: false,
);

Finder ruleKey(String key) => find.byKey(ValueKey(key));

Future<({Harness h, FakeRulesBackend backend})> openRules(
  WidgetTester tester, {
  Size size = const Size(1200, 1600),
  double text = 1,
  ProviderKind kind = ProviderKind.gmail,
  void Function(Harness h, FakeRulesBackend backend)? before,
}) async {
  tester.view
    ..physicalSize = size
    ..devicePixelRatio = 1;
  tester.platformDispatcher.textScaleFactorTestValue = text;
  addTearDown(tester.view.reset);
  addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
  final h = await Harness.create();
  final provider = await h.addAccount('a1', provider: kind);
  if (kind != ProviderKind.gmail) {
    provider.labels[0] = const Label(id: 'Label_12', name: 'Viaggi', kind: LabelKind.cartella);
  }
  provider.deliver(msg('x', subject: 'Una email'));
  await h.addAccount('b1', provider: ProviderKind.icloud);
  h.consent.address = 'a1@example.com';
  h.microsoft.address = 'a1@example.com';
  final backend = switch (kind) {
    ProviderKind.microsoft => FakeOutlookRules([mineRule, webRule]),
    ProviderKind.imap || ProviderKind.icloud => FakeSieveRules([mineRule]),
    ProviderKind.gmail => FakeRulesBackend([mineRule, webRule]),
  };
  getIt.registerSingleton<RulesBackend>(backend, instanceName: 'a1');
  before?.call(h, backend);
  LocaleSettings.setLocaleSync(AppLocale.it);
  await tester.pumpWidget(TranslationProvider(child: const PostinoApp()));
  unawaited(Routefly.navigate(routePaths.posta.path));
  await tester.pumpAndSettle();
  unawaited(Routefly.push<void>(routePaths.impostazioni.path));
  await tester.pumpAndSettle();
  await tapRule(tester, ruleKey('settings-rules-a1'));
  return (h: h, backend: backend);
}

Future<void> tapRule(WidgetTester tester, Finder finder) async {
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

Future<void> writeRule(WidgetTester tester, String key, String text) async {
  await tester.enterText(find.descendant(of: ruleKey(key), matching: find.byType(EditableText)), text);
  await tester.pumpAndSettle();
}

Future<void> pressEsc(WidgetTester tester) async {
  await tester.sendKeyEvent(LogicalKeyboardKey.escape);
  await tester.pumpAndSettle();
}
