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
import 'package:postino/core/domain/rules/rules_backend.dart';
import 'package:postino/core/domain/rules/rules_repository.dart';
import 'package:postino/design_system/design_system.dart';
import 'package:postino/features/posta/presentation/conversation_view.dart';
import 'package:postino/features/posta/presentation/triage_messages.dart';
import 'package:postino/features/posta/presentation/triage_screen.dart';
import 'package:postino/i18n/strings.g.dart';
import 'package:postino/main.dart';
import 'package:routefly/routefly.dart';

import '../../support/fake_mail_provider.dart';
import '../../support/fake_rules_backend.dart';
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
}) async {
  tester.view
    ..physicalSize = size
    ..devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  _h = await Harness.create();
  _h.consent.address = 'a1@example.com';
  _h.microsoft.address = 'a1@example.com';
  _mail = await _h.addAccount('a1', provider: provider);
  if (provider == ProviderKind.microsoft) {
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
  _rules = provider == ProviderKind.microsoft ? FakeOutlookRules(known) : FakeRulesBackend(known);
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
      await _start(tester, [_ada, _ada, _ada], provider: ProviderKind.imap);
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
      expect(tester.takeAnnouncements().map((a) => a.message), contains('Regola creata'));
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
      expect(find.textContaining('non è stato completato'), findsOneWidget);
      expect(_subject, 'Oggetto 3');
      _h.microsoft.failure = null;
      await _tap(tester, find.text('Consenti'));
      expect(_by('triage-rule-consent'), findsNothing);
      await _create(tester);
      expect((_subject, _rules.log.length), ('Oggetto 4', 1));
    });
  });

  group('«Modifica»', () {
    Future<void> edit(WidgetTester tester) async {
      await _start(tester, [_ada, _ada, _ada, 'zoe@example.com', _bea], size: const Size(1000, 1600));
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
}
