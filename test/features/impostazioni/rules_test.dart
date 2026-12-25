// The list of the Regole of an Account (#444): what it says, offline, and what opens.
import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:postino/core/domain/result.dart';
import 'package:postino/design_system/design_system.dart';

import '../../support/rules_app.dart';

void main() {
  testWidgets('only the Accounts whose Provider has Regole show them', (tester) async {
    await openRules(tester);
    await pressEsc(tester);
    expect(ruleKey('settings-rules-a1'), findsOneWidget);
    expect(ruleKey('settings-auto-labels-b1'), findsOneWidget);
    expect(ruleKey('settings-rules-b1'), findsNothing);
  });

  testWidgets('the list says each Regola, and opens on the web those Postino cannot express', (tester) async {
    final t = await openRules(tester);
    expect(find.text('Da: @acme.com · ha allegato'), findsOneWidget);
    expect(find.text('Applica Etichetta Viaggi, archivia'), findsOneWidget);
    expect(find.text('MODIFICABILI SOLO IN GMAIL'), findsOneWidget);
    await tapRule(tester, ruleKey('rule-w1'));
    expect(t.h.links.opened.single.toString(), contains('mail.google.com'));
    expect(t.h.links.opened.single.fragment, 'settings/filters');
    expect(ruleKey('rule-save'), findsNothing);
    expect(t.h.consent.runs, 0);
  });

  testWidgets('offline the latest list is read-only; back online it can be changed', (tester) async {
    final t = await openRules(tester);
    t.backend.listFailure = const OfflineFailure();
    t.h.connectivity.online = false;
    await tester.pumpAndSettle();
    expect(ruleKey('rules-offline'), findsOneWidget);
    expect(ruleKey('rule-f1'), findsOneWidget);
    expect(tester.widget<PostinoSettingsItem>(ruleKey('rule-f1')).onTap, isNull);
    expect(tester.widget<PostinoButton>(ruleKey('rule-new')).onPressed, isNull);
    t.backend.listFailure = null;
    t.h.connectivity.online = true;
    await tester.pumpAndSettle();
    expect(ruleKey('rules-offline'), findsNothing);
    expect(tester.widget<PostinoSettingsItem>(ruleKey('rule-f1')).onTap, isNotNull);
  });

  testWidgets('a reading that ends after the network is gone does not make the list editable', (tester) async {
    final t = await openRules(tester);
    final gate = Completer<void>();
    t.backend.listGate = gate.future;
    t.h.connectivity.online = true;
    await tester.pump();
    t.h.connectivity.online = false;
    await tester.pump();
    gate.complete();
    await tester.pumpAndSettle();
    expect(ruleKey('rules-offline'), findsOneWidget);
    expect(tester.widget<PostinoSettingsItem>(ruleKey('rule-f1')).onTap, isNull);
  });

  testWidgets('the screen reader hears the Regole as buttons, and those of the web as such', (tester) async {
    final semantics = tester.ensureSemantics();
    await openRules(tester);
    expect(
      tester.getSemantics(ruleKey('rule-f1')),
      isSemantics(isButton: true, label: 'Da: @acme.com · ha allegato\nApplica Etichetta Viaggi, archivia'),
    );
    expect(
      tester.getSemantics(ruleKey('rule-w1')),
      isSemantics(isButton: true, hint: 'Modificabile solo in Gmail: si apre nel browser'),
    );
    semantics.dispose();
  });

  testWidgets('offline with no list ever read, nothing says that there is one', (tester) async {
    await openRules(tester, before: (_, b) => b.listFailure = const OfflineFailure());
    expect(find.textContaining('ultimo elenco'), findsNothing);
    expect(find.textContaining('Per leggere e modificare'), findsOneWidget);
  });

  testWidgets('a reading that fails says why, and can be tried again', (tester) async {
    final t = await openRules(tester, before: (_, b) => b.listFailure = const RejectedFailure('quota'));
    expect(ruleKey('rules-failed'), findsOneWidget);
    expect(find.textContaining('quota'), findsOneWidget);
    t.backend.listFailure = null;
    await tapRule(tester, find.text('Riprova'));
    expect(ruleKey('rules-failed'), findsNothing);
    expect(ruleKey('rule-f1'), findsOneWidget);
  });

  testWidgets('offline, a filter of the web does not promise to open', (tester) async {
    final semantics = tester.ensureSemantics();
    final t = await openRules(tester);
    t.h.connectivity.online = false;
    await tester.pumpAndSettle();
    expect(tester.getSemantics(ruleKey('rule-w1')), isSemantics(isButton: false, hint: ''));
    semantics.dispose();
  });
}
