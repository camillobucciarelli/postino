// The Regole of an IMAP Account in the app (#446): what its server cannot do, the script of someone else, the service
// that is missing or elsewhere.
import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:postino/core/domain/account.dart';
import 'package:postino/core/domain/result.dart';
import 'package:postino/core/domain/rules/mail_rule.dart';
import 'package:postino/core/domain/rules/rule_content.dart';
import 'package:postino/core/domain/rules/rule_trait.dart';
import 'package:postino/core/domain/rules/rules_repository.dart';
import 'package:postino/core/domain/rules/rules_server.dart';
import 'package:postino/core/domain/rules/rules_status.dart';
import 'package:postino/design_system/design_system.dart';
import 'package:postino/main.dart';

import '../../support/fake_sieve_rules.dart';
import '../../support/harness.dart';
import '../../support/rules_app.dart';

const _phone = Size(360, 760);
const _foreignRow = MailRule(
  id: 'sieve:altrove',
  conditions: [RuleTrait(RuleTraitKind.otherCondition)],
  actions: [RuleTrait(RuleTraitKind.otherAction)],
  editable: false,
);
const _everything = {
  RuleTraitKind.hasAttachment,
  RuleTraitKind.applyLabel,
  RuleTraitKind.archive,
  RuleTraitKind.star,
  RuleTraitKind.markRead,
  RuleTraitKind.delete,
};
const _confirm = RulesStatus(link: RulesLink.confirm, foreign: true);
const _off = RulesStatus(link: RulesLink.off, foreign: true);
final _noService = ruleKey('rules-failed');

Future<({Harness h, FakeSieveRules backend})> _open(
  WidgetTester tester, {
  Size size = const Size(1200, 1600),
  double text = 1,
  RulesStatus status = const RulesStatus(link: RulesLink.on),
  Failure? failure,
  bool foreign = false,
}) async {
  final t = await openRules(
    tester,
    size: size,
    text: text,
    kind: ProviderKind.imap,
    before: (h, b) {
      (b as FakeSieveRules)
        ..status = status
        ..listFailure = failure
        ..rules[0] = MailRule.of('f1', RuleContent(from: '@acme.com', labelId: 'Label_12'));
      if (foreign) b.rules.add(_foreignRow);
    },
  );
  return (h: t.h, backend: t.backend as FakeSieveRules);
}

Future<void> _fill(WidgetTester tester) async {
  await tapRule(tester, ruleKey('rule-new'));
  await writeRule(tester, 'rule-from', 'bea.it');
  await tapRule(tester, ruleKey('rule-read'));
}

bool _enabled(WidgetTester tester, String key) => tester.widget<PostinoButton>(ruleKey(key)).onPressed != null;

Finder _button(String label) => find.widgetWithText(PostinoButton, label);

/// The dialog opens once the database, which answers outside the fake time, has said the server now there.
Future<void> _openServer(WidgetTester tester, [Finder? button]) async {
  button == null ? await tapRule(tester, ruleKey('rules-server')) : await tapRule(tester, button);
  await _settleServer(tester);
  expect(ruleKey('rules-server-host'), findsOneWidget);
}

Future<void> _settleServer(WidgetTester tester) async {
  for (var i = 0; i < 3; i++) {
    await tester.runAsync(pumpEventQueue);
    await tester.pumpAndSettle();
  }
}

Future<RulesServer?> _server(WidgetTester tester) =>
    tester.runAsync<RulesServer?>(() => getIt<RulesRepository>().watchServer('a1').first);

void main() {
  testWidgets('created, changed in place and deleted, with no word of Gmail', (tester) async {
    final t = await _open(tester);
    expect(find.textContaining('server della tua posta'), findsOneWidget);
    await _fill(tester);
    expect(find.textContaining('Gmail'), findsNothing);
    await tapRule(tester, ruleKey('rule-save'));
    expect(find.text('Da: @bea.it'), findsOneWidget);
    await tapRule(tester, ruleKey('rule-f1'));
    await tapRule(tester, ruleKey('rule-star'));
    await tapRule(tester, ruleKey('rule-save'));
    await tapRule(tester, ruleKey('rule-new1'));
    await tapRule(tester, ruleKey('rule-delete'));
    await tapRule(tester, _button('Elimina'));
    expect(t.backend.log, ['create new1', 'update f1', 'delete new1']);
    expect(ruleKey('rule-new1'), findsNothing);
  });

  testWidgets('the Etichetta, a folder, and Archivia exclude each other; the Stella has no delay to say', (
    tester,
  ) async {
    await _open(tester);
    await tapRule(tester, ruleKey('rule-f1'));
    expect(tester.widget<PostinoSwitchRow>(ruleKey('rule-archive')).onChanged, isNull);
    expect(find.textContaining('scegli o l\'Etichetta o «Archivia»'), findsOneWidget);
    expect(find.textContaining('Outlook'), findsNothing);
    expect(tester.widget<PostinoSwitchRow>(ruleKey('rule-star')).description, isNull);
  });

  group('the script of someone else', () {
    for (final size in [_phone, const Size(1200, 1600)]) {
      testWidgets('is changed only after the confirmation, ${size.width.round()} wide', (tester) async {
        final t = await _open(tester, size: size, status: _confirm);
        await _fill(tester);
        await tapRule(tester, ruleKey('rule-save'));
        expect(find.textContaining('il resto del testo non cambia'), findsOneWidget);
        // The focus is on «Annulla»: nothing is written, and the form stays as filled in.
        await tester.sendKeyEvent(LogicalKeyboardKey.enter);
        await tester.pumpAndSettle();
        expect(t.backend.log, isEmpty);
        expect(find.text('bea.it'), findsOneWidget);
        expect(ruleKey('rule-busy'), findsNothing);
        expect(ruleKey('rule-error'), findsNothing);

        await tapRule(tester, ruleKey('rule-save'));
        await tapRule(tester, _button('Aggiungi e salva'));
        expect(t.backend.log, ['activate foreign: true', 'create new1']);
        expect(ruleKey('rule-new1'), findsOneWidget);
      });
    }

    testWidgets('Esc on the question writes nothing and keeps the form', (tester) async {
      final t = await _open(tester, status: _confirm);
      await _fill(tester);
      await tapRule(tester, ruleKey('rule-save'));
      await pressEsc(tester);
      expect(t.backend.log, isEmpty);
      expect(ruleKey('rule-save'), findsOneWidget);
    });

    testWidgets('a form left while it saves asks nothing; the list says that it was not saved', (tester) async {
      final t = await _open(tester, status: _confirm);
      final gate = Completer<void>();
      await _fill(tester);
      t.backend.writeGate = gate.future;
      await tester.ensureVisible(ruleKey('rule-save'));
      await tester.pump();
      await tester.tap(ruleKey('rule-save'));
      await tester.pump(const Duration(milliseconds: 50));
      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await tester.pump(const Duration(milliseconds: 60));
      // Still on screen, on its way out.
      expect(ruleKey('rule-save'), findsOneWidget);
      gate.complete();
      await tester.pumpAndSettle();
      expect(_button('Aggiungi e salva'), findsNothing);
      expect(t.backend.log, isEmpty);
      expect(ruleKey('rule-save'), findsNothing);
      expect(find.textContaining('solo dopo la tua conferma'), findsOneWidget);
    });

    testWidgets('a refusal after the yes stays in the form with its reason', (tester) async {
      final t = await _open(tester, status: _confirm);
      t.backend.activateFailure = const RejectedFailure('QUOTA');
      await _fill(tester);
      await tapRule(tester, ruleKey('rule-save'));
      await tapRule(tester, _button('Aggiungi e salva'));
      expect(t.backend.log, isEmpty);
      expect(find.textContaining('QUOTA'), findsOneWidget);
    });

    testWidgets('its rules are one row, that the screen reader hears and that opens nothing', (tester) async {
      final semantics = tester.ensureSemantics();
      await _open(tester, foreign: true);
      expect(ruleKey('rules-elsewhere'), findsOneWidget);
      expect(find.text('FATTE ALTROVE'), findsOneWidget);
      expect(tester.widget<PostinoSettingsItem>(ruleKey('rules-elsewhere')).onTap, isNull);
      expect(ruleKey('rule-sieve:altrove'), findsNothing);
      expect(
        tester.getSemantics(ruleKey('rules-elsewhere')),
        isSemantics(isButton: false, label: 'Altre regole sul server'),
      );
      expect(find.semantics.byLabel(RegExp('Scritte con un altro programma')), findsOne);
      semantics.dispose();
    });
  });

  group('not running', () {
    testWidgets('it is said, and nothing happens by itself; «Riattiva» asks before touching their script', (
      tester,
    ) async {
      final t = await _open(tester, status: _off);
      expect(ruleKey('rules-off'), findsOneWidget);
      expect(t.backend.log, isEmpty);
      await tapRule(tester, _button('Riattiva'));
      await tapRule(tester, _button('Annulla'));
      expect(t.backend.log, isEmpty);
      await tapRule(tester, _button('Riattiva'));
      await tapRule(tester, _button('Aggiungi il richiamo'));
      expect(t.backend.log, ['activate foreign: true']);
      expect(ruleKey('rules-off'), findsNothing);
    });

    testWidgets('with no script active there is nothing of others to ask about', (tester) async {
      final t = await _open(tester, status: const RulesStatus(link: RulesLink.off));
      await tapRule(tester, _button('Riattiva'));
      expect(t.backend.log, ['activate foreign: false']);
      expect(ruleKey('rules-off'), findsNothing);
    });

    testWidgets('«Riattiva» refused says why, and can be tried again', (tester) async {
      final t = await _open(tester, status: const RulesStatus(link: RulesLink.off));
      t.backend.activateFailure = const OfflineFailure();
      await tapRule(tester, _button('Riattiva'));
      expect(ruleKey('rules-activate-failed'), findsOneWidget);
      expect(ruleKey('rules-off'), findsOneWidget);
      t.backend.activateFailure = null;
      await tapRule(tester, _button('Riattiva'));
      expect(ruleKey('rules-activate-failed'), findsNothing);
      expect(ruleKey('rules-off'), findsNothing);
    });

    testWidgets('«Riattiva» over a script that came meanwhile asks for «Riattiva», not for a save', (tester) async {
      final t = await _open(tester, status: const RulesStatus(link: RulesLink.off));
      t.backend.status = _off;
      await tapRule(tester, _button('Riattiva'));
      expect(t.backend.log, isEmpty);
      final said = find.descendant(
        of: ruleKey('rules-activate-failed'),
        matching: find.textContaining('scegli di nuovo «Riattiva»'),
      );
      expect(said, findsOneWidget);
      expect(find.textContaining('Salva di nuovo'), findsNothing);
      await tapRule(tester, _button('Riattiva'));
      await tapRule(tester, _button('Aggiungi il richiamo'));
      expect(t.backend.log, ['activate foreign: true']);
    });

    testWidgets('a new Regola turns them back on after the confirmation, and the banner goes', (tester) async {
      final t = await _open(tester, status: const RulesStatus(link: RulesLink.off));
      await _fill(tester);
      await tapRule(tester, ruleKey('rule-save'));
      await tapRule(tester, _button('Riattiva e salva'));
      expect(t.backend.log, ['activate foreign: false', 'create new1']);
      expect(ruleKey('rules-off'), findsNothing);
    });

    for (final (link, key) in [(RulesLink.blocked, 'rules-blocked'), (RulesLink.unreadable, 'rules-unreadable')]) {
      testWidgets('${link.name}: explained, with no new Regola nor «Riattiva»', (tester) async {
        await _open(tester, status: RulesStatus(link: link, foreign: true));
        expect(ruleKey(key), findsOneWidget);
        expect(_enabled(tester, 'rule-new'), isFalse);
        expect(_button('Riattiva'), findsNothing);
      });
    }

    for (final (obstacle, text) in [
      (RulesObstacle.noInclude, 'un solo script alla volta'),
      (RulesObstacle.unreadableScript, 'non sa leggere'),
    ]) {
      testWidgets('blocked says its own reason: ${obstacle.name}', (tester) async {
        await _open(
          tester,
          status: RulesStatus(link: RulesLink.blocked, foreign: true, obstacle: obstacle),
        );
        expect(find.textContaining(text), findsOneWidget);
      });
    }

    testWidgets('blocked with Regole there: they are not active; with none, only that none can be created', (
      tester,
    ) async {
      final t = await _open(tester, status: const RulesStatus(link: RulesLink.blocked, foreign: true));
      expect(find.text('Le Regole di Postino non sono attive'), findsOneWidget);
      expect(find.textContaining('non seguono le tue Regole'), findsOneWidget);
      await tapRule(tester, ruleKey('rule-f1'));
      await tapRule(tester, ruleKey('rule-delete'));
      await tapRule(tester, _button('Elimina'));
      expect(t.backend.log, ['delete f1']);
      expect(find.text('Non puoi creare Regole in questo Account'), findsOneWidget);
      expect(find.textContaining('non seguono le tue Regole'), findsNothing);
    });
  });

  group('what the server cannot do', () {
    testWidgets('is there, switched off, and the screen reader hears why', (tester) async {
      final semantics = tester.ensureSemantics();
      await _open(
        tester,
        status: const RulesStatus(link: RulesLink.on, unsupported: _everything),
      );
      await tapRule(tester, ruleKey('rule-new'));
      for (final (key, why) in [
        ('rule-attachment', 'non supporta questa condizione'),
        ('rule-label', 'non supporta questa Azione'),
        ('rule-archive', 'non supporta questa Azione'),
        ('rule-star', 'non supporta questa Azione'),
        ('rule-read', 'non supporta questa Azione'),
        ('rule-trash', 'non supporta questa Azione'),
      ]) {
        await tester.ensureVisible(ruleKey(key));
        await tester.pumpAndSettle();
        switch (tester.widget(ruleKey(key))) {
          case final PostinoSwitchRow row:
            expect(row.onChanged, isNull, reason: key);
          case final PostinoSettingsItem row:
            expect(row.onTap, isNull, reason: key);
        }
        expect(tester.getSemantics(ruleKey(key)).label, contains(why), reason: key);
      }
      semantics.dispose();
    });

    testWidgets('chosen already, it is refused here and can be taken away', (tester) async {
      final t = await _open(
        tester,
        status: const RulesStatus(link: RulesLink.on, unsupported: {RuleTraitKind.applyLabel}),
      );
      await tapRule(tester, ruleKey('rule-f1'));
      await tapRule(tester, ruleKey('rule-read'));
      await tapRule(tester, ruleKey('rule-save'));
      expect(find.textContaining('un\'Azione che hai scelto'), findsWidgets);
      expect(t.backend.log, isEmpty);
      await tapRule(tester, ruleKey('rule-label'));
      await tapRule(tester, ruleKey('rule-label-none'));
      await tapRule(tester, ruleKey('rule-save'));
      expect(t.backend.log, ['update f1']);
    });
  });

  group('the service', () {
    for (final (problem, text, byHand) in const [
      (RulesServerProblem.missing, 'non risponde nessun servizio', true),
      (RulesServerProblem.notEncrypted, 'non offre una connessione cifrata', true),
      (RulesServerProblem.untrusted, 'certificato', true),
      (RulesServerProblem.referred, 'rimanda a un altro server', true),
      (RulesServerProblem.login, 'non accetta l\'accesso', false),
    ]) {
      testWidgets('${problem.name}: said in plain words, and never a way around the encryption', (tester) async {
        await _open(tester, failure: RulesServerFailure(problem));
        expect(find.descendant(of: _noService, matching: find.textContaining(text)), findsOneWidget);
        expect(
          find.descendant(of: _noService, matching: _button('Inserisci il server')),
          byHand ? findsOne : findsNothing,
        );
        expect(_enabled(tester, 'rule-new'), isFalse);
        expect(find.textContaining('comunque'), findsNothing);
      });
    }

    testWidgets('a port or a host that cannot be is refused, and nothing is saved', (tester) async {
      await _open(tester);
      await _openServer(tester);
      await writeRule(tester, 'rules-server-host', 'sieve.example.org');
      for (final port in ['0', '70000', '65536', '-1', 'x', '']) {
        await writeRule(tester, 'rules-server-port', port);
        await tapRule(tester, ruleKey('rules-server-save'));
        await _settleServer(tester);
        expect(ruleKey('rules-server-host'), findsOneWidget, reason: port);
        expect(await _server(tester), isNull, reason: port);
      }
      await writeRule(tester, 'rules-server-port', '65535');
      await writeRule(tester, 'rules-server-host', 'https://sieve.example.org');
      await tapRule(tester, ruleKey('rules-server-save'));
      await _settleServer(tester);
      expect(await _server(tester), isNull);
      await writeRule(tester, 'rules-server-host', 'sieve.example.org');
      await tapRule(tester, ruleKey('rules-server-save'));
      await _settleServer(tester);
      expect(await _server(tester), const RulesServer(host: 'sieve.example.org', port: 65535));
    });

    testWidgets('its server is given by hand, kept, changed and given back to the mail', (tester) async {
      final t = await _open(tester, failure: const RulesServerFailure(RulesServerProblem.missing));
      await _openServer(tester, find.descendant(of: _noService, matching: _button('Inserisci il server')));
      await tapRule(tester, ruleKey('rules-server-save'));
      expect(await _server(tester), isNull);

      await writeRule(tester, 'rules-server-host', ' sieve.example.org ');
      await writeRule(tester, 'rules-server-port', '2000');
      t.backend.listFailure = null;
      await tester.testTextInput.receiveAction(TextInputAction.done);
      await _settleServer(tester);
      expect(await _server(tester), const RulesServer(host: 'sieve.example.org', port: 2000));
      expect(_noService, findsNothing);
      expect(ruleKey('rule-f1'), findsOneWidget);
      expect(find.text('sieve.example.org, porta 2000'), findsOneWidget);

      await _openServer(tester);
      await tapRule(tester, ruleKey('rules-server-reset'));
      await _settleServer(tester);
      expect(await _server(tester), isNull);
      expect(find.text('Quello della posta, porta 4190'), findsOneWidget);
    });
  });

  testWidgets('offline the latest list is read-only, and nothing says that the Regole are off', (tester) async {
    final t = await _open(tester, status: _off, foreign: true);
    t.backend.listFailure = const OfflineFailure();
    t.h.connectivity.online = false;
    await tester.pumpAndSettle();
    expect(ruleKey('rules-offline'), findsOneWidget);
    expect(ruleKey('rules-off'), findsNothing);
    expect(ruleKey('rules-elsewhere'), findsOneWidget);
    expect(tester.widget<PostinoSettingsItem>(ruleKey('rule-f1')).onTap, isNull);
    expect(_enabled(tester, 'rule-new'), isFalse);
  });

  testWidgets('from the keyboard: Tab reaches «Inserisci il server», Enter opens it on the host, Esc closes', (
    tester,
  ) async {
    await _open(tester, failure: const RulesServerFailure(RulesServerProblem.missing));
    bool focused() {
      final context = primaryFocus?.context;
      return context?.findAncestorWidgetOfExactType<PostinoButton>()?.label == 'Inserisci il server';
    }

    for (var i = 0; i < 12 && !focused(); i++) {
      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      await tester.pump();
    }
    expect(focused(), isTrue);
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await _settleServer(tester);
    expect(
      find.descendant(of: ruleKey('rules-server-host'), matching: find.byType(EditableText)).evaluate().single.widget,
      isA<EditableText>().having((e) => e.focusNode.hasFocus, 'focus', isTrue),
    );
    await pressEsc(tester);
    expect(ruleKey('rules-server-host'), findsNothing);
    expect(focused(), isTrue);
  });

  group('at 200%', () {
    for (final size in [_phone, const Size(1200, 800)]) {
      for (final (name, status, failure) in [
        ('off', _off, null),
        ('blocked', const RulesStatus(link: RulesLink.blocked, foreign: true, unsupported: _everything), null),
        ('unreadable', const RulesStatus(link: RulesLink.unreadable), null),
        for (final p in RulesServerProblem.values) (p.name, _off, RulesServerFailure(p)),
      ]) {
        testWidgets('the page with $name fits ${size.width.round()} px', (tester) async {
          await _open(tester, size: size, text: 2, status: status, failure: failure, foreign: true);
          await _openServer(tester);
          expect(ruleKey('rules-server-save'), findsOneWidget);
          expect(tester.takeException(), isNull);
        });
      }

      testWidgets('form and confirmation fit ${size.width.round()} px', (tester) async {
        await _open(
          tester,
          size: size,
          text: 2,
          status: const RulesStatus(
            link: RulesLink.confirm,
            foreign: true,
            unsupported: {RuleTraitKind.star, RuleTraitKind.hasAttachment},
          ),
        );
        await _fill(tester);
        await tapRule(tester, ruleKey('rule-save'));
        expect(_button('Aggiungi e salva').hitTestable(), findsOneWidget);
        expect(tester.takeException(), isNull);
      });
    }
  });
}
