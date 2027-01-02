// «Crea una Regola per questo mittente?» in the Sessione di smistamento (#447), in the app with a FakeRulesBackend.
import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:postino/core/domain/account.dart';
import 'package:postino/core/domain/mail_action.dart';
import 'package:postino/core/domain/mail_sync.dart';
import 'package:postino/core/domain/message.dart';
import 'package:postino/core/domain/result.dart';
import 'package:postino/core/domain/rules/mail_rule.dart';
import 'package:postino/core/domain/rules/rule_content.dart';
import 'package:postino/core/domain/rules/rule_trait.dart';
import 'package:postino/core/domain/rules/rules_backend.dart';
import 'package:postino/core/domain/rules/rules_repository.dart';
import 'package:postino/core/domain/rules/rules_status.dart';
import 'package:postino/design_system/design_system.dart';
import 'package:postino/features/posta/presentation/conversation_view.dart';
import 'package:postino/features/posta/presentation/triage_messages.dart';
import 'package:postino/features/posta/presentation/triage_screen.dart';
import 'package:postino/i18n/strings.g.dart';
import 'package:postino/main.dart';
import 'package:routefly/routefly.dart';

import '../../support/fake_mail_provider.dart';
import '../../support/fake_rules_backend.dart';
import '../../support/fake_sieve_rules.dart';
import '../../support/harness.dart';

const _ada = 'ada@example.com';
const _bea = 'bea@example.com';

late Harness _h;
late FakeMailProvider _mail;
late FakeRulesBackend _rules;

/// A Sessione of the Account `a1`, one card for each of [senders], named `1`, `2`… the oldest first; with [other],
/// also of `a2`, whose cards come after.
Future<void> _start(
  WidgetTester tester,
  List<String> senders, {
  List<String> other = const [],
  ProviderKind provider = ProviderKind.gmail,
  Size size = const Size(420, 900),
  List<MailRule> known = const [],
  Set<String> starred = const {},
  RulesStatus status = const RulesStatus(link: RulesLink.on),
  Failure? failure,
}) async {
  tester.view
    ..physicalSize = size
    ..devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  _h = await Harness.create();
  _h.consent.address = 'a1@example.com';
  _h.microsoft.address = 'a1@example.com';
  _mail = await _h.addAccount('a1', provider: provider);
  if (provider != ProviderKind.gmail) {
    _mail.labels[0] = const Label(id: 'Label_12', name: 'Viaggi', kind: LabelKind.cartella);
  }
  void deliver(FakeMailProvider p, String id, String from, int minute) => p.deliver(
    msg(
      id,
      subject: 'Oggetto $id',
      from: from,
      date: DateTime.utc(2026, 10, 1, 9, minute),
      isStarred: starred.contains(id),
    ),
  );
  for (final (i, from) in senders.indexed) {
    deliver(_mail, '${i + 1}', from, i);
  }
  _rules = switch (provider) {
    ProviderKind.microsoft => FakeOutlookRules(known),
    ProviderKind.imap => FakeSieveRules(known)..status = status,
    _ => FakeRulesBackend(known),
  };
  _rules.listFailure = failure;
  getIt.registerSingleton<RulesBackend>(_rules, instanceName: 'a1');
  if (other.isNotEmpty) {
    final p = await _h.addAccount('a2', provider: provider);
    getIt.registerSingleton<RulesBackend>(FakeRulesBackend(), instanceName: 'a2');
    for (final (i, from) in other.indexed) {
      deliver(p, 'b${i + 1}', from, 30 + i);
    }
  }
  if (known.isNotEmpty) await tester.runAsync(() => getIt<RulesRepository>().refresh('a1'));
  LocaleSettings.setLocaleSync(AppLocale.it);
  await tester.pumpWidget(TranslationProvider(child: const PostinoApp()));
  unawaited(Routefly.navigate(routePaths.posta.path));
  await _settle(tester);
  await tester.tap(find.widgetWithText(PostinoButton, 'Smista'));
  await _settle(tester);
  expect(find.byType(TriageScreen), findsOneWidget);
}

/// The database and the queue answer outside the fake time of the test.
Future<void> _settle(WidgetTester tester) async {
  for (var i = 0; i < 6; i++) {
    await tester.pump(const Duration(milliseconds: 100));
    await tester.runAsync(pumpEventQueue);
  }
  await tester.pump();
}

Finder _by(String key) => find.byKey(ValueKey(key));
final _offer = _by('triage-offer');
final _sheet = _by('triage-rule-sentence');

Future<void> _tap(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.tap(finder);
  await _settle(tester);
}

Future<void> _do(WidgetTester tester, String direction) => _tap(tester, _by('triage-$direction'));

Future<void> _key(WidgetTester tester, LogicalKeyboardKey key, {String? character}) async {
  await tester.sendKeyEvent(key, character: character);
  await _settle(tester);
}

Future<void> _open(WidgetTester tester) async {
  await _tap(tester, find.widgetWithText(PostinoButton, 'Crea Regola'));
  expect(_sheet, findsOneWidget);
}

Future<void> _create(WidgetTester tester) => _tap(tester, _by('triage-rule-create'));

Future<void> _windowOver(WidgetTester tester) async {
  _h.clock.advance(PostinoMotion.undoWindow);
  await tester.pump(PostinoMotion.undoWindow + const Duration(seconds: 1));
  await _settle(tester);
}

Future<void> _label(WidgetTester tester) async {
  await _key(tester, LogicalKeyboardKey.keyL, character: 'l');
  await tester.tap(find.descendant(of: find.byType(PostinoLabelPicker), matching: find.text('Viaggi')));
  await _settle(tester);
  await _key(tester, LogicalKeyboardKey.escape);
}

String? get _subject => switch (find.byType(PostinoTriageCard).evaluate()) {
  final cards when cards.isEmpty => null,
  final cards => (cards.last.widget as PostinoTriageCard).subject,
};

String _text(WidgetTester tester, String key) => tester.widget<Text>(_by(key)).data!;

String _strip(WidgetTester tester) => tester.widget<PostinoTriageProgress>(find.byType(PostinoTriageProgress)).label;

bool get _cardFocused => primaryFocus?.debugLabel == 'scheda';

Future<List<String>> _labelsOf(WidgetTester tester, String id) async =>
    (await tester.runAsync(() => messagesOf('a1', 't-$id')))!.single.labelIds;

/// «Crea» pressed after two Archivia, and the sheet closed: the save waits for the result.
Future<Completer<void>> _closedWhileSaving(WidgetTester tester, List<String> senders) async {
  await _start(tester, senders);
  await _do(tester, 'left');
  await _do(tester, 'left');
  await _open(tester);
  final gate = Completer<void>();
  _rules.writeGate = gate.future;
  await _create(tester);
  await _key(tester, LogicalKeyboardKey.escape);
  expect(_sheet, findsNothing);
  return gate;
}

/// Another page opens over the one of [finder], as from a notification.
Future<void> _pageOver(WidgetTester tester, Finder finder) async {
  unawaited(
    Navigator.of(
      tester.element(finder),
    ).push(PageRouteBuilder<void>(pageBuilder: (_, _, _) => const Focus(autofocus: true, child: Text('Pagina sopra')))),
  );
  await _settle(tester);
}

/// Leaves the Sessione and starts another.
Future<void> _again(WidgetTester tester) async {
  await _do(tester, 'exit');
  await _tap(tester, find.widgetWithText(PostinoButton, 'Smista'));
}

void main() {
  group('the offer', () {
    testWidgets('comes at the second same Azione on the same address, not in a row too, without the focus', (
      tester,
    ) async {
      final semantics = tester.ensureSemantics();
      await _start(tester, [_ada, _bea, 'Ada@Example.com', _ada]);
      await _do(tester, 'left');
      await _do(tester, 'left');
      expect(_offer, findsNothing, reason: 'another sender');
      await _do(tester, 'left');
      expect(_offer, findsOneWidget);
      expect(_cardFocused, isTrue);
      expect(
        [for (final a in tester.takeAnnouncements()) a.message].where((m) => m.contains('Regola')),
        isEmpty,
        reason: 'the live region says it, once',
      );
      expect(
        tester.getSemantics(find.descendant(of: _offer, matching: find.byType(Semantics)).first),
        isSemantics(
          isLiveRegion: true,
          label:
              'Crea una Regola per questo mittente?\n'
              'Quando arriva un messaggio da $_ada: Archivia.',
        ),
      );
      expect(
        tester.getTopLeft(_offer).dy,
        lessThan(tester.getTopLeft(find.byType(PostinoTriageCard)).dy),
        reason: 'over the card',
      );
      semantics.dispose();
    });

    testWidgets('another Azione, or the same on another Account, is not the same', (tester) async {
      await _start(tester, [_ada, _ada, _ada], other: [_ada, _ada]);
      await _do(tester, 'left');
      await _do(tester, 'right');
      await _do(tester, 'skip');
      await _do(tester, 'left');
      expect(_offer, findsNothing);
      await _do(tester, 'left');
      expect(_offer, findsOneWidget);
    });

    testWidgets('an Azione taken back does not count; the offer goes with it, and comes back with another', (
      tester,
    ) async {
      await _start(tester, [_ada, _ada, _ada]);
      await _do(tester, 'left');
      await _do(tester, 'undo');
      await _do(tester, 'left');
      expect(_offer, findsNothing);
      await _do(tester, 'left');
      expect(_offer, findsOneWidget);
      await _do(tester, 'undo');
      expect(_offer, findsNothing);
      await _do(tester, 'left');
      expect(_offer, findsOneWidget);
    });

    for (final (direction, actions) in const [('right', 'Segna come letto'), ('up', 'Stella'), ('down', 'Elimina')]) {
      testWidgets('for $actions', (tester) async {
        await _start(tester, [_ada, _ada, _ada]);
        await _do(tester, direction);
        await _do(tester, direction);
        expect(find.textContaining('$_ada: $actions.'), findsOneWidget);
      });
    }

    testWidgets('for the same Etichetta', (tester) async {
      await _start(tester, [_ada, _ada, _ada]);
      await _label(tester);
      await _label(tester);
      expect(find.textContaining('Applica Etichetta Viaggi.'), findsOneWidget);
    });

    testWidgets('never for Salta and Togli stella', (tester) async {
      await _start(tester, [_ada, _ada, _ada, _ada, _ada], starred: {'1', '2'});
      await _do(tester, 'up');
      await _do(tester, 'up');
      await _do(tester, 'skip');
      await _do(tester, 'skip');
      expect(_offer, findsNothing);
      expect(_subject, 'Oggetto 5');
    });

    testWidgets('Archivia in the whole Conversazione counts as its outcome', (tester) async {
      await _start(tester, [_ada, _ada, _ada]);
      await _do(tester, 'left');
      await _key(tester, LogicalKeyboardKey.enter);
      expect(find.byType(ConversationView), findsOneWidget);
      await _key(tester, LogicalKeyboardKey.keyE, character: 'e');
      expect(_offer, findsOneWidget);
    });

    testWidgets('closed it does not come back, and the card has the focus', (tester) async {
      await _start(tester, [_ada, _ada, _ada, _ada]);
      await _do(tester, 'left');
      await _do(tester, 'left');
      await _tap(tester, find.text('Non ora'));
      expect(_offer, findsNothing);
      expect(_cardFocused, isTrue);
      await _do(tester, 'left');
      expect(_offer, findsNothing);
      await _do(tester, 'undo');
      await _do(tester, 'left');
      expect(_offer, findsNothing);
    });

    testWidgets('ignored it goes with the next card and does not come back; another Azione has its own', (
      tester,
    ) async {
      await _start(tester, [for (var i = 0; i < 7; i++) _ada]);
      await _do(tester, 'left');
      await _do(tester, 'left');
      await _do(tester, 'skip');
      expect(_offer, findsNothing);
      await _do(tester, 'left');
      expect(_offer, findsNothing);
      await _do(tester, 'up');
      await _do(tester, 'up');
      expect(find.textContaining('$_ada: Stella.'), findsOneWidget);
    });

    testWidgets('not on an Account without Regole', (tester) async {
      await _start(tester, [_ada, _ada, _ada], provider: ProviderKind.icloud);
      await _do(tester, 'left');
      await _do(tester, 'left');
      expect(_offer, findsNothing);
    });

    testWidgets('not for a Regola of the latest list', (tester) async {
      await _start(
        tester,
        [_ada, _ada, _ada, _ada],
        known: [MailRule.of('f1', RuleContent(from: 'Ada@example.com', archive: true))],
      );
      await _do(tester, 'left');
      await _do(tester, 'left');
      expect(_offer, findsNothing);
      await _do(tester, 'up');
      await _do(tester, 'up');
      expect(_offer, findsOneWidget);
    });

    testWidgets('on the last card it is over the summary, and the keys still work after «Non ora»', (tester) async {
      await _start(tester, [_ada, _ada]);
      await _do(tester, 'left');
      await _do(tester, 'left');
      expect(find.text('Fatto per oggi'), findsOneWidget);
      expect(_offer, findsOneWidget);
      await _tap(tester, find.text('Non ora'));
      await _key(tester, LogicalKeyboardKey.keyZ, character: 'z');
      expect(_subject, 'Oggetto 2');
    });

    for (final (size, scale) in const [(Size(360, 640), 2.0), (Size(740, 360), 1.0), (Size(320, 568), 1.0)]) {
      testWidgets('the offer and the sheet fit $size with text at $scale', (tester) async {
        tester.platformDispatcher.textScaleFactorTestValue = scale;
        addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
        await _start(tester, [_ada, _ada, _ada], size: size);
        await _key(tester, LogicalKeyboardKey.arrowDown);
        await _key(tester, LogicalKeyboardKey.arrowDown);
        expect(tester.takeException(), isNull);
        expect(tester.getSize(find.byType(PostinoTriageCard)).height, greaterThan(120));
        await _open(tester);
        expect(tester.takeException(), isNull);
        await _create(tester);
        expect(_rules.log, ['create new1']);
      });
    }
  });

  group('the keyboard', () {
    testWidgets('reaches the offer, opens it and closes the sheet; nothing acts under it', (tester) async {
      await _start(tester, [_ada, _ada, _ada, _ada]);
      await _do(tester, 'left');
      await _do(tester, 'left');
      await tester.sendKeyDownEvent(LogicalKeyboardKey.shiftLeft);
      await _key(tester, LogicalKeyboardKey.tab);
      await _key(tester, LogicalKeyboardKey.tab);
      await tester.sendKeyUpEvent(LogicalKeyboardKey.shiftLeft);
      await _key(tester, LogicalKeyboardKey.enter);
      expect(_sheet, findsOneWidget);
      for (final (key, character) in const [
        (LogicalKeyboardKey.arrowLeft, null),
        (LogicalKeyboardKey.arrowDown, null),
        (LogicalKeyboardKey.keyJ, 'j'),
        (LogicalKeyboardKey.keyE, 'e'),
        (LogicalKeyboardKey.keyS, 's'),
        (LogicalKeyboardKey.keyZ, 'z'),
      ]) {
        await _key(tester, key, character: character);
      }
      expect(_sheet, findsOneWidget);
      expect(_subject, 'Oggetto 3');
      expect(_strip(tester), '3 di 4');
      await _key(tester, LogicalKeyboardKey.escape);
      expect(_sheet, findsNothing);
      expect(find.byType(TriageScreen), findsOneWidget);
      expect(_offer, findsOneWidget, reason: 'neither closed nor ignored');
      expect(_rules.log, isEmpty);
      await _key(tester, LogicalKeyboardKey.arrowRight);
      expect(_subject, 'Oggetto 4');
    });
  });

  group('«Crea»', () {
    testWidgets('takes the cards counted on the sheet out of the Sessione; Annulla brings them back in one step', (
      tester,
    ) async {
      await _start(tester, [_ada, _ada, _ada, _bea, _ada, _bea], other: [_ada]);
      await _do(tester, 'left');
      await _do(tester, 'left');
      await _open(tester);
      expect(_text(tester, 'triage-rule-sentence'), 'Quando arriva un messaggio da $_ada: Archivia.');
      expect(_text(tester, 'triage-rule-cards'), startsWith('Vale subito per 2 conversazioni'));
      expect(_by('triage-rule-deletes'), findsNothing);
      await _create(tester);
      expect(_sheet, findsNothing);
      expect(_offer, findsNothing);
      expect(_rules.rules.single.content, RuleContent(from: _ada, archive: true));
      expect(_rules.applied, isEmpty, reason: 'only the cards, never the rest of the inbox');
      expect((_subject, _strip(tester), _cardFocused), ('Oggetto 4', '4 di 7 · 1 Regola creata', true));
      await _windowOver(tester);
      expect(
        {for (final c in _mail.actionCalls) c.$1: c.$2},
        {
          for (final id in ['1', '2', '3', '5']) id: const Archive(),
        },
      );
      await _do(tester, 'undo');
      expect((_subject, _strip(tester)), ('Oggetto 3', '3 di 7 · 1 Regola creata'));
      for (final id in ['3', '5']) {
        expect(await _labelsOf(tester, id), [inboxLabelId], reason: id);
      }
      expect(await _labelsOf(tester, '2'), isEmpty);
      expect(find.textContaining('La Regola resta su Gmail'), findsOneWidget);
      expect(find.byType(PostinoSnackbar), findsNothing, reason: 'nothing over the commands');
      expect(_rules.log, ['create new1'], reason: 'never deleted');
      await _do(tester, 'skip');
      expect(_by('triage-rule-stays'), findsNothing);
      await _do(tester, 'skip');
      expect(_subject, 'Oggetto 5', reason: 'its card is there again');
    });

    testWidgets('within the window Annulla leaves nothing to the Provider', (tester) async {
      await _start(tester, [_ada, _ada, _ada, _ada]);
      await _do(tester, 'right');
      await _do(tester, 'right');
      await _open(tester);
      await _create(tester);
      expect(find.text('Fatto per oggi'), findsOneWidget);
      await _do(tester, 'undo');
      await _windowOver(tester);
      expect({for (final c in _mail.actionCalls) c.$1}, {'1', '2'});
    });

    testWidgets('the summary counts the cards and lists the Regole', (tester) async {
      await _start(tester, [_ada, _ada, _ada, _bea, _bea]);
      await _do(tester, 'down');
      await _do(tester, 'down');
      await _open(tester);
      expect(_text(tester, 'triage-rule-deletes'), 'Anche i messaggi futuri di $_ada vanno nel Cestino.');
      await _create(tester);
      await _do(tester, 'up');
      await _do(tester, 'up');
      await _open(tester);
      expect(_text(tester, 'triage-rule-cards'), startsWith('Nessuna delle conversazioni'));
      await _create(tester);
      expect(_strip(tester), '5 di 5 · 2 Regole create');
      final summary = tester.widget<PostinoTriageSummary>(find.byType(PostinoTriageSummary));
      expect({for (final c in summary.counts) c.label: c.count}, {'Con Stella': 2, 'Eliminate': 3});
      expect(summary.createdTitle, 'Regole create');
      expect(summary.created, [(title: 'Da: $_ada', detail: 'Elimina'), (title: 'Da: $_bea', detail: 'Stella')]);
      await _key(tester, LogicalKeyboardKey.keyZ, character: 'z');
      expect(_subject, 'Oggetto 5', reason: 'the keys work on the summary too');
      await _do(tester, 'undo');
      await _do(tester, 'undo');
      expect(_subject, 'Oggetto 3');
    });

    testWidgets('an Etichetta goes on the cards, and Annulla takes it off', (tester) async {
      await _start(tester, [_ada, _ada, _ada, _bea]);
      await _label(tester);
      await _label(tester);
      await _open(tester);
      await _create(tester);
      expect(_subject, 'Oggetto 4');
      expect(await _labelsOf(tester, '3'), contains('Label_12'));
      await _do(tester, 'undo');
      expect(await _labelsOf(tester, '3'), isNot(contains('Label_12')));
      expect(await _labelsOf(tester, '2'), contains('Label_12'));
    });

    testWidgets('a card that leaves while the sheet is open is no longer counted nor taken', (tester) async {
      await _start(tester, [_ada, _ada, _bea, _ada, _ada]);
      await _do(tester, 'left');
      await _do(tester, 'left');
      await _open(tester);
      _mail.deliver(msg('5', subject: 'Oggetto 5', isRead: true, date: DateTime.utc(2026, 10, 1, 9, 4)));
      unawaited(getIt<MailSync>().syncAll());
      await _settle(tester);
      expect(_text(tester, 'triage-rule-cards'), startsWith('Vale subito per 1 conversazione '));
      await _create(tester);
      await _windowOver(tester);
      expect({for (final c in _mail.actionCalls) c.$1}, {'1', '2', '4'});
    });

    testWidgets('an error stays on the sheet with its reason, and no card moves', (tester) async {
      await _start(tester, [_ada, _ada, _ada, _ada]);
      await _do(tester, 'left');
      await _do(tester, 'left');
      await _open(tester);
      _rules.createFailure = const RejectedFailure('quota');
      await _create(tester);
      expect(find.descendant(of: _by('triage-rule-error'), matching: find.textContaining('quota')), findsOneWidget);
      expect((_subject, _strip(tester)), ('Oggetto 3', '3 di 4'));
      _rules.createFailure = null;
      await _create(tester);
      expect(_sheet, findsNothing);
      expect(_strip(tester), '4 di 4 · 1 Regola creata');
    });

    testWidgets('pressed twice it creates one Regola', (tester) async {
      await _start(tester, [_ada, _ada, _ada]);
      await _do(tester, 'left');
      await _do(tester, 'left');
      await _open(tester);
      final gate = Completer<void>();
      _rules.writeGate = gate.future;
      await tester.tap(_by('triage-rule-create'));
      await tester.tap(_by('triage-rule-create'));
      await _settle(tester);
      expect(_by('triage-rule-saving'), findsOneWidget);
      await tester.tap(_by('triage-rule-create'));
      gate.complete();
      await _settle(tester);
      expect(_rules.log, ['create new1']);
      expect(_strip(tester), '3 di 3 · 1 Regola creata');
    });

    testWidgets('closed while it saves, the Regola counts and no card moves', (tester) async {
      await _start(tester, [_ada, _ada, _ada, _ada]);
      await _do(tester, 'left');
      await _do(tester, 'left');
      await _open(tester);
      final gate = Completer<void>();
      _rules.writeGate = gate.future;
      await _create(tester);
      await _key(tester, LogicalKeyboardKey.escape);
      expect(_sheet, findsNothing);
      expect(_strip(tester), '3 di 4');
      gate.complete();
      await _settle(tester);
      expect((_subject, _strip(tester)), ('Oggetto 3', '3 di 4 · 1 Regola creata'));
      expect(_offer, findsNothing);
      expect(await _labelsOf(tester, '3'), [inboxLabelId]);
      expect(find.textContaining('nessuna conversazione è stata spostata'), findsOneWidget);
    });

    testWidgets('closed while it saves, a failure is said with its reason, and the offer is back', (tester) async {
      final gate = await _closedWhileSaving(tester, [_ada, _ada, _ada, _ada]);
      _rules.createFailure = const RejectedFailure('quota');
      gate.complete();
      await _settle(tester);
      expect(find.descendant(of: find.byType(PostinoSnackbar), matching: find.textContaining('quota')), findsOneWidget);
      expect(_offer, findsOneWidget);
      expect((_subject, _strip(tester)), ('Oggetto 3', '3 di 4'));
      _rules.createFailure = null;
      await _open(tester);
      await _create(tester);
      expect(_strip(tester), '4 di 4 · 1 Regola creata');
    });

    testWidgets('while it saves the same Regola is not offered again, not after an Annulla either', (tester) async {
      final gate = await _closedWhileSaving(tester, [_ada, _ada, _ada, _ada, _ada]);
      expect(_offer, findsNothing);
      await _do(tester, 'undo');
      await _do(tester, 'left');
      expect(_offer, findsNothing);
      await _do(tester, 'left');
      expect(_offer, findsNothing);
      gate.complete();
      await _settle(tester);
      expect(_offer, findsNothing);
      expect(_rules.log, ['create new1']);
      expect(_strip(tester), '4 di 5 · 1 Regola creata');
    });

    testWidgets('a failure after the Azione was taken back: offered again only at the second one', (tester) async {
      final gate = await _closedWhileSaving(tester, [_ada, _ada, _ada]);
      _rules.createFailure = const RejectedFailure('quota');
      await _do(tester, 'undo');
      gate.complete();
      await _settle(tester);
      expect(_offer, findsNothing);
      await tester.tap(find.text('Chiudi'));
      await _settle(tester);
      await _do(tester, 'left');
      expect(_offer, findsOneWidget);
    });

    testWidgets('a reply from another sender during the save keeps its card in the Sessione', (tester) async {
      await _start(tester, [_ada, _ada, _ada, _ada]);
      await _do(tester, 'down');
      await _do(tester, 'down');
      await _open(tester);
      final gate = Completer<void>();
      _rules.writeGate = gate.future;
      await _create(tester);
      _mail.deliver(
        msg('r', conversationId: 't-3', from: _bea, subject: 'Re: Oggetto 3', date: DateTime.utc(2026, 10, 2)),
      );
      unawaited(getIt<MailSync>().syncAll());
      await _settle(tester);
      gate.complete();
      await _settle(tester);
      expect(_subject, 'Re: Oggetto 3');
      await _windowOver(tester);
      expect({for (final c in _mail.actionCalls) c.$1}, {'1', '2', '4'});
    });

    testWidgets('a card the sheet did not count stays, though the sender writes there during the save', (tester) async {
      await _start(tester, [_ada, _ada, _ada, _bea]);
      await _do(tester, 'down');
      await _do(tester, 'down');
      await _open(tester);
      final gate = Completer<void>();
      _rules.writeGate = gate.future;
      await _create(tester);
      _mail.deliver(msg('r', conversationId: 't-4', subject: 'Re: Oggetto 4', date: DateTime.utc(2026, 10, 2)));
      unawaited(getIt<MailSync>().syncAll());
      await _settle(tester);
      gate.complete();
      await _settle(tester);
      expect(_subject, 'Re: Oggetto 4');
    });

    testWidgets('with another page over it, only the sheet goes, and the focus stays on the page', (tester) async {
      await _start(tester, [_ada, _ada, _ada, _bea]);
      await _do(tester, 'left');
      await _do(tester, 'left');
      await _open(tester);
      final gate = Completer<void>();
      _rules.writeGate = gate.future;
      await _create(tester);
      await _pageOver(tester, _sheet);
      gate.complete();
      await _settle(tester);
      expect(find.text('Pagina sopra'), findsOneWidget);
      expect(_cardFocused, isFalse);
      Navigator.of(tester.element(find.text('Pagina sopra'))).pop();
      await _settle(tester);
      expect(_sheet, findsNothing);
      expect((_subject, _strip(tester)), ('Oggetto 4', '4 di 4 · 1 Regola creata'));
      expect(_cardFocused, isTrue, reason: 'the page over it is gone');
      // On desktop the page over it is in the Navigator above the panel (#425), not in the one of the pages.
    }, variant: const TargetPlatformVariant({TargetPlatform.android, TargetPlatform.macOS}));

    testWidgets('the cards a Regola took with the Stella are gone through: not in a later Sessione', (tester) async {
      await _start(tester, [_ada, _ada, _ada, _bea]);
      await _do(tester, 'up');
      await _do(tester, 'up');
      await _open(tester);
      await _create(tester);
      await _again(tester);
      expect((_subject, _strip(tester)), ('Oggetto 4', '1 di 1'));
    });

    testWidgets('brought back by Annulla, they are in a later Sessione', (tester) async {
      await _start(tester, [_ada, _ada, _ada, _bea]);
      await _label(tester);
      await _label(tester);
      await _open(tester);
      await _create(tester);
      await _do(tester, 'undo');
      await _again(tester);
      expect((_subject, _strip(tester)), ('Oggetto 3', '1 di 2'));
    });

    testWidgets('when a card cannot come back, Annulla touches none', (tester) async {
      await _start(tester, [_ada, _ada, _ada, _ada, _bea], provider: ProviderKind.microsoft);
      await _do(tester, 'down');
      await _do(tester, 'down');
      await _open(tester);
      await _create(tester);
      await _windowOver(tester);
      _mail
        ..removeRemotely('4')
        ..deliverOutsideWindow(msg('4', subject: 'Oggetto 4', labelIds: [trashLabelId]));
      unawaited(getIt<MailSync>().syncAll());
      await _settle(tester);
      _mail.goOffline();
      await _do(tester, 'undo');
      expect(_subject, 'Oggetto 5');
      expect(await _labelsOf(tester, '3'), [trashLabelId]);
      _mail.goOnline();
      await _tap(tester, find.text('Riprova'));
      // More than one turn of the queue: the messages come back from the Provider first.
      await _settle(tester);
      expect(_subject, 'Oggetto 3');
      for (final id in ['3', '4']) {
        expect(await _labelsOf(tester, id), [inboxLabelId], reason: id);
      }
    });

    testWidgets('an Annulla that could not bring every card back can be tried again', (tester) async {
      // As on Outlook, whose Cestino is not synced.
      await _start(tester, [_ada, _ada, _ada, _ada, _bea], provider: ProviderKind.microsoft);
      await _do(tester, 'down');
      await _do(tester, 'down');
      await _open(tester);
      await _create(tester);
      await _windowOver(tester);
      for (final id in ['3', '4']) {
        _mail
          ..removeRemotely(id)
          ..deliverOutsideWindow(msg(id, subject: 'Oggetto $id', labelIds: [trashLabelId]));
      }
      unawaited(getIt<MailSync>().syncAll());
      await _settle(tester);
      _mail.goOffline();
      await _do(tester, 'undo');
      expect(_subject, 'Oggetto 5');
      expect(_by('triage-rule-stays'), findsNothing);
      _mail.goOnline();
      await _tap(tester, find.text('Riprova'));
      // More than one turn of the queue: the messages come back from the Provider first.
      await _settle(tester);
      expect(_subject, 'Oggetto 3');
      for (final id in ['3', '4']) {
        expect(await _labelsOf(tester, id), [inboxLabelId], reason: id);
      }
      expect(_by('triage-rule-stays'), findsOneWidget);
    });

    testWidgets('the Sessione gone while it saves, nothing breaks', (tester) async {
      await _start(tester, [_ada, _ada, _ada]);
      await _do(tester, 'left');
      await _do(tester, 'left');
      await _open(tester);
      final gate = Completer<void>();
      _rules.writeGate = gate.future;
      await _create(tester);
      unawaited(Routefly.navigate(routePaths.posta.path));
      await _settle(tester);
      expect(find.byType(TriageScreen), findsNothing);
      gate.complete();
      await _settle(tester);
      expect(tester.takeException(), isNull);
      expect(_rules.log, ['create new1']);
      expect(find.textContaining('nessuna conversazione è stata spostata'), findsOneWidget);
    });
  });

  group('the permission', () {
    testWidgets('on Gmail «Crea» asks for it; refused, nothing moves and it can be asked again', (tester) async {
      await _start(tester, [_ada, _ada, _ada, _bea]);
      _rules.granted = () => _h.consent.runs > 0;
      _h.consent.failure = const MissingPermissionFailure();
      await _do(tester, 'left');
      await _do(tester, 'left');
      await _open(tester);
      expect(_h.consent.runs, 0);
      await _create(tester);
      expect(find.textContaining('non ha dato il permesso'), findsOneWidget);
      expect((_subject, _rules.log.length), ('Oggetto 3', 0));
      _h.consent.failure = null;
      await _create(tester);
      expect(_h.consent.runs, 1);
      expect((_subject, _rules.log.length), ('Oggetto 4', 1));
    });

    testWidgets('on Microsoft the sheet explains it, and «Consenti» asks', (tester) async {
      await _start(tester, [_ada, _ada, _ada, _bea], provider: ProviderKind.microsoft);
      _rules.readable = _rules.granted = () => _h.microsoft.runs > 0;
      await _do(tester, 'left');
      await _do(tester, 'left');
      await _open(tester);
      expect(_by('triage-rule-consent'), findsOneWidget);
      expect(find.textContaining('Outlook chiede un permesso'), findsOneWidget);
      expect(tester.widget<PostinoButton>(_by('triage-rule-create')).onPressed, isNull);
      _h.microsoft.failure = const CancelledFailure();
      await _tap(tester, find.text('Consenti'));
      expect(find.textContaining('Outlook chiede un permesso'), findsOneWidget, reason: 'as in the Impostazioni');
      expect(_subject, 'Oggetto 3');
      _h.microsoft.failure = null;
      await _tap(tester, find.text('Consenti'));
      expect(_by('triage-rule-consent'), findsNothing);
      await _create(tester);
      expect((_subject, _rules.log.length), ('Oggetto 4', 1));
    });
  });

  group('«Consenti»', () {
    Future<void> start(WidgetTester tester, List<MailRule> known) async {
      await _start(tester, [_ada, _ada, _ada], provider: ProviderKind.microsoft);
      _rules.rules.addAll(known);
      _rules.readable = _rules.granted = () => _h.microsoft.runs > 0;
      await _do(tester, 'left');
      await _do(tester, 'left');
      await _open(tester);
    }

    testWidgets('allowed, the list is read: one that stops the others is said', (tester) async {
      await start(tester, [MailRule.of('f1', RuleContent(from: _bea, star: true), stops: true)]);
      expect(find.text('Una regola precedente interrompe le altre'), findsNothing);
      await _tap(tester, find.text('Consenti'));
      expect(find.text('Una regola precedente interrompe le altre'), findsOneWidget);
    });

    testWidgets('a refusal that trying again does not solve is said', (tester) async {
      await start(tester, const []);
      _h.microsoft.failure = const AdminConsentFailure();
      await _tap(tester, find.text('Consenti'));
      expect(find.textContaining("Chiedi all'amministratore"), findsOneWidget);
      expect(find.text('Consenti'), findsOneWidget);
    });
  });

  group('«Modifica»', () {
    Future<void> edit(WidgetTester tester, {ProviderKind provider = ProviderKind.gmail}) async {
      await _start(
        tester,
        [_ada, _ada, _ada, 'zoe@example.com', _bea],
        size: const Size(1000, 1600),
        provider: provider,
      );
      await _do(tester, 'left');
      await _do(tester, 'left');
      await _open(tester);
      await _tap(tester, _by('triage-rule-edit'));
      expect(_by('rule-save'), findsOneWidget);
    }

    testWidgets('opens the whole form filled in; saved there, it is the Regola created', (tester) async {
      await edit(tester);
      expect(
        tester
            .widget<EditableText>(find.descendant(of: _by('rule-from'), matching: find.byType(EditableText)))
            .controller
            .text,
        _ada,
      );
      expect(tester.widget<PostinoSwitchRow>(_by('rule-archive')).value, isTrue);
      expect(_by('rule-existing'), findsNothing);
      expect(_text(tester, 'rule-waiting'), startsWith('Vale subito per 1 conversazione '));
      await tester.enterText(find.descendant(of: _by('rule-from'), matching: find.byType(EditableText)), '');
      await _settle(tester);
      expect(_text(tester, 'rule-waiting'), startsWith('Nessuna'));
      await tester.enterText(
        find.descendant(of: _by('rule-from'), matching: find.byType(EditableText)),
        '@example.com',
      );
      await _settle(tester);
      expect(_text(tester, 'rule-waiting'), startsWith('Vale subito per 3 conversazioni '));
      await _tap(tester, _by('rule-star'));
      await _tap(tester, _by('rule-save'));
      expect(_by('rule-save'), findsNothing);
      expect(_sheet, findsNothing);
      expect(_rules.rules.single.content, RuleContent(from: '@example.com', archive: true, star: true));
      expect(_strip(tester), '5 di 5 · 1 Regola creata');
      expect(await _labelsOf(tester, '5'), [starredLabelId]);
      await _do(tester, 'undo');
      expect(_subject, 'Oggetto 3');
      expect(await _labelsOf(tester, '5'), [inboxLabelId]);
    });

    testWidgets('a card the form did not count stays, though the sender writes there during the save', (tester) async {
      await edit(tester);
      final gate = Completer<void>();
      _rules.writeGate = gate.future;
      await _tap(tester, _by('rule-save'));
      _mail.deliver(msg('r', conversationId: 't-4', subject: 'Re: Oggetto 4', date: DateTime.utc(2026, 10, 2)));
      unawaited(getIt<MailSync>().syncAll());
      await _settle(tester);
      gate.complete();
      await _settle(tester);
      expect(_sheet, findsNothing);
      expect(_subject, 'Re: Oggetto 4');
    });

    testWidgets('the Sessione gone while its form saves: the message says how it went', (tester) async {
      await edit(tester);
      final gate = Completer<void>();
      _rules.writeGate = gate.future;
      await _tap(tester, _by('rule-save'));
      unawaited(Routefly.navigate(routePaths.posta.path));
      await _settle(tester);
      expect(find.byType(TriageScreen), findsNothing);
      gate.complete();
      await _settle(tester);
      expect(_rules.log, hasLength(1));
      expect(find.textContaining('nessuna conversazione è stata spostata'), findsOneWidget);
    });

    for (final (provider, text, count) in const [
      (ProviderKind.gmail, 'Ogg', 'Nessuna'),
      (ProviderKind.gmail, 'oggetto 3', 'Vale subito per 1 '),
      (ProviderKind.microsoft, 'Ogg', 'Vale subito per 1 '),
      (ProviderKind.imap, 'oGG', 'Vale subito per 1 '),
    ]) {
      testWidgets('${provider.name}: the subject «$text» takes the cards that the Provider would', (tester) async {
        await edit(tester, provider: provider);
        await tester.enterText(find.descendant(of: _by('rule-subject'), matching: find.byType(EditableText)), text);
        await _settle(tester);
        expect(_text(tester, 'rule-waiting'), startsWith(count));
        await _tap(tester, _by('rule-save'));
        expect(_subject, count == 'Nessuna' ? 'Oggetto 3' : 'Oggetto 4');
      });
    }

    testWidgets('with another page over it, only the form goes', (tester) async {
      await edit(tester);
      final gate = Completer<void>();
      _rules.writeGate = gate.future;
      await _tap(tester, _by('rule-save'));
      await _pageOver(tester, _by('rule-save'));
      gate.complete();
      await _settle(tester);
      expect(find.text('Pagina sopra'), findsOneWidget);
      Navigator.of(tester.element(find.text('Pagina sopra'))).pop();
      await _settle(tester);
      expect(_by('rule-save'), findsNothing);
      expect(_strip(tester), '4 di 5 · 1 Regola creata');
    });

    testWidgets('closed without saving nothing changes', (tester) async {
      await edit(tester);
      await _key(tester, LogicalKeyboardKey.escape);
      expect(_by('rule-save'), findsNothing);
      expect(_sheet, findsOneWidget);
      expect(tester.widget<PostinoButton>(_by('triage-rule-create')).onPressed, isNotNull);
      expect(_rules.log, isEmpty);
      await _key(tester, LogicalKeyboardKey.escape);
      expect((_subject, _strip(tester)), ('Oggetto 3', '3 di 5'));
    });

    testWidgets('left while it saves, the sheet says how it went', (tester) async {
      await edit(tester);
      final gate = Completer<void>();
      _rules
        ..writeGate = gate.future
        ..createFailure = const RejectedFailure('quota');
      await _tap(tester, _by('rule-save'));
      await _key(tester, LogicalKeyboardKey.escape);
      expect(_by('triage-rule-saving'), findsOneWidget);
      gate.complete();
      await _settle(tester);
      expect(_by('triage-rule-error'), findsOneWidget);
      expect(_subject, 'Oggetto 3');
    });
  });

  group('on an IMAP Account', () {
    const confirm = RulesStatus(link: RulesLink.confirm, foreign: true);

    Future<void> twoStars(WidgetTester tester, {RulesStatus? status, Failure? failure}) async {
      await _start(
        tester,
        [_ada, _ada, _ada],
        provider: ProviderKind.imap,
        size: const Size(1000, 1600),
        status: status ?? const RulesStatus(link: RulesLink.on),
        failure: failure,
      );
      await _do(tester, 'up');
      await _do(tester, 'up');
    }

    for (final (name, status, failure) in const [
      ('no service', null, RulesServerFailure(RulesServerProblem.missing)),
      ('offline', null, OfflineFailure()),
      ('a script that cannot call Postino', RulesStatus(link: RulesLink.blocked, foreign: true), null),
      ('a script of Postino changed', RulesStatus(link: RulesLink.unreadable), null),
      ('no Stella', RulesStatus(link: RulesLink.on, unsupported: {RuleTraitKind.star}), null),
    ]) {
      testWidgets('nothing is offered with $name', (tester) async {
        await twoStars(tester, status: status, failure: failure);
        expect(_offer, findsNothing);
      });
    }

    testWidgets('the server without a service is asked once', (tester) async {
      await twoStars(tester, failure: const RulesServerFailure(RulesServerProblem.missing));
      await _do(tester, 'up');
      expect((_rules as FakeSieveRules).reads, 1);
    });

    testWidgets('«Crea» takes the cards; Annulla says that the Regola stays on the server', (tester) async {
      await twoStars(tester);
      await _open(tester);
      expect(find.textContaining('Gmail'), findsNothing);
      await _create(tester);
      expect(_rules.log, ['create new1']);
      await _key(tester, LogicalKeyboardKey.keyZ, character: 'z');
      expect(find.text('La Regola resta sul server'), findsOneWidget);
    });

    testWidgets('the script of someone else is changed only after the confirmation', (tester) async {
      await twoStars(tester, status: confirm);
      await _open(tester);
      await _create(tester);
      expect(find.text('Cambiare lo script attivo sul server?'), findsOneWidget);
      // The focus is on «Annulla».
      await _key(tester, LogicalKeyboardKey.enter);
      expect(_rules.log, isEmpty);
      expect(_sheet, findsOneWidget);
      await _create(tester);
      await _tap(tester, find.widgetWithText(PostinoButton, 'Aggiungi e salva'));
      expect(_rules.log, ['activate foreign: true', 'create new1']);
      expect(_sheet, findsNothing);
    });

    testWidgets('a Regola that the server does not run is not «creata», and no card moves', (tester) async {
      await twoStars(tester);
      (_rules as FakeSieveRules).refuseToRun = true;
      await _open(tester);
      await _create(tester);
      expect(find.text('Riattivare le Regole di Postino?'), findsOneWidget);
      await _key(tester, LogicalKeyboardKey.enter);
      expect(_sheet, findsOneWidget);
      expect(_subject, 'Oggetto 3');
      expect(find.textContaining('Regola creata'), findsNothing);
      (_rules as FakeSieveRules).refuseToRun = false;
      await _create(tester);
      await _tap(tester, find.widgetWithText(PostinoButton, 'Riattiva e salva'));
      expect(_rules.log, ['create new1', 'activate foreign: false']);
      expect(_sheet, findsNothing);
    });

    testWidgets('from the whole form too', (tester) async {
      await twoStars(tester, status: confirm);
      await _open(tester);
      await _tap(tester, _by('triage-rule-edit'));
      await _tap(tester, _by('rule-save'));
      await _tap(tester, find.widgetWithText(PostinoButton, 'Aggiungi e salva'));
      expect(_rules.log, ['activate foreign: true', 'create new1']);
      expect(_by('rule-save'), findsNothing);
      expect(_sheet, findsNothing);
    });
  });
}
