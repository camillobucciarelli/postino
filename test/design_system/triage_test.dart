// The components of the Sessione di smistamento (#442): goldens, tap targets, and what the deck does with a drag.
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart' show CustomSemanticsAction;
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:postino/design_system/design_system.dart';

import '../support/golden_grid.dart';

void _noop() {}

const _actions = <PostinoTriageDirection, PostinoSwipeAction>{
  PostinoTriageDirection.left: (label: 'Archivia', icon: PostinoIcons.archive, tone: PostinoSwipeTone.archive),
  PostinoTriageDirection.down: (label: 'Elimina', icon: PostinoIcons.trash, tone: PostinoSwipeTone.delete),
  PostinoTriageDirection.up: (label: 'Aggiungi Stella', icon: PostinoIcons.star, tone: PostinoSwipeTone.star),
  PostinoTriageDirection.right: (label: 'Segna come letto', icon: PostinoIcons.mailOpen, tone: PostinoSwipeTone.read),
};

PostinoTriageCard _card(PostinoTriageDirection? toward, {bool armed = false, String preview = 'Ciao, ti allego…'}) =>
    PostinoTriageCard(
      account: (color: PostinoAccountColor.blue, initial: 'L'),
      accountName: 'lavoro@example.com',
      time: '09:42',
      sender: 'Marco Lenti',
      address: 'marco.lenti@example.com',
      subject: 'Preventivo aggiornato per il cantiere di via Rossi',
      preview: preview,
      countLabel: '3 messaggi',
      attachments: const [(name: 'Preventivo.pdf', size: '1,2 MB')],
      moreLabel: 'Tocca per leggere tutto',
      stamp: _actions[toward],
      armed: armed,
    );

Widget _sized(Widget child) => SizedBox(height: 420, child: child);

final Map<String, Widget Function()> _components = {
  'triage_card': () => _sized(_card(null)),
  'triage_card_dragged': () => _sized(_card(PostinoTriageDirection.up)),
  'triage_card_armed': () => _sized(_card(PostinoTriageDirection.left, armed: true)),
  'triage_deck': () => _sized(
    PostinoTriageDeck(
      cardKey: 1,
      builder: _card,
      actions: _actions,
      onAct: (_) => true,
      onOpen: _noop,
      semanticLabel: '7 di 12: Marco Lenti',
      behind: 5,
    ),
  ),
  'triage_action_bar': () => PostinoTriageActionBar(
    actions: _actions,
    active: PostinoTriageDirection.left,
    onAct: (_) {},
    skipLabel: 'Salta',
    onSkip: _noop,
    replyLabel: 'Rispondi ora',
    onReply: _noop,
  ),
  'triage_progress': () => const PostinoTriageProgress(
    label: '7 di 12',
    value: .5,
    progressLabel: 'Conversazioni smistate',
    exitLabel: 'Esci dallo smistamento',
    onExit: _noop,
    undoLabel: 'Annulla ultima azione',
    onUndo: _noop,
  ),
  'triage_summary': () => const SizedBox(
    height: 640,
    child: PostinoTriageSummary(
      title: 'Fatto per oggi',
      body: '9 conversazioni smistate in 3 minuti.',
      counts: [
        (icon: PostinoIcons.archive, tone: PostinoSwipeTone.archive, label: 'Archiviate', count: 6),
        (icon: PostinoIcons.star, tone: PostinoSwipeTone.star, label: 'Con Stella', count: 3),
        (icon: PostinoIcons.arrowRight, tone: null, label: 'Saltate', count: 3),
      ],
      doneLabel: 'Torna alla posta',
      onDone: _noop,
    ),
  ),
  'triage_summary_created': () => const SizedBox(
    height: 900,
    child: PostinoTriageSummary(
      title: 'Fatto per oggi',
      body: '9 conversazioni smistate in 3 minuti.',
      counts: [(icon: PostinoIcons.archive, tone: PostinoSwipeTone.archive, label: 'Archiviate', count: 9)],
      createdTitle: 'Regole create',
      created: [
        (title: 'Da: offerte@example.com', detail: 'Archivia'),
        (title: 'Da: avvisi@example.com', detail: 'Applica Etichetta Viaggi, segna come letto'),
      ],
      doneLabel: 'Torna alla posta',
      onDone: _noop,
    ),
  ),
};

void main() {
  testComponentGoldens(_components);

  testWidgets('what was created is a heading and one node for each', (tester) async {
    final semantics = tester.ensureSemantics();
    await tester.pumpWidget(
      MaterialApp(
        theme: PostinoTheme.light(),
        home: const PostinoTriageSummary(
          title: 'Fatto',
          counts: [],
          createdTitle: 'Regole create',
          created: [(title: 'Da: a@b.it', detail: 'Archivia')],
          doneLabel: 'Torna',
          onDone: _noop,
        ),
      ),
    );
    expect(tester.getSemantics(find.text('REGOLE CREATE')), isSemantics(isHeader: true, label: 'Regole create'));
    expect(tester.getSemantics(find.text('Archivia')), isSemantics(label: 'Da: a@b.it\nArchivia'));
    semantics.dispose();
  });

  group('the layout', () {
    const notice = ValueKey('notice');
    const card = ValueKey('card');
    const commands = ValueKey('commands');
    Future<void> pump(WidgetTester tester, Size size, {double? high}) async {
      tester.view
        ..physicalSize = size
        ..devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        Directionality(
          textDirection: TextDirection.ltr,
          child: PostinoTriageLayout(
            notice: high == null ? null : SizedBox(key: notice, height: high),
            card: const SizedBox.expand(key: card),
            commands: const SizedBox(key: commands, height: 120),
          ),
        ),
      );
    }

    double top(WidgetTester tester, Key key) => tester.getTopLeft(find.byKey(key)).dy;

    testWidgets('a notice goes over the card, which gives it the room', (tester) async {
      await pump(tester, const Size(400, 800));
      final alone = tester.getSize(find.byKey(card)).height;
      await pump(tester, const Size(400, 800), high: 100);
      expect(top(tester, notice), 0);
      expect(top(tester, card), greaterThan(100));
      expect(tester.getSize(find.byKey(card)).height, alone - 100);
      expect(top(tester, commands), 680);
    });

    testWidgets('a notice too high scrolls before the card gets small', (tester) async {
      await pump(tester, const Size(400, 800), high: 700);
      expect(tester.getSize(find.byKey(card)).height, greaterThan(800 * .3));
      expect(top(tester, commands), 680);
    });

    testWidgets('in a window too low it goes over the commands', (tester) async {
      await pump(tester, const Size(800, 360), high: 60);
      expect(tester.getTopLeft(find.byKey(notice)).dx, greaterThan(400));
      expect(top(tester, commands), top(tester, notice) + 60);
    });
  });

  group('the deck', () {
    late List<PostinoTriageDirection> acted;
    late List<PostinoTriageDirection?> armed;
    late int opened;

    Future<void> pump(WidgetTester tester, {bool goes = true, String preview = 'Breve', bool still = false}) async {
      acted = [];
      armed = [];
      opened = 0;
      await tester.pumpWidget(
        MaterialApp(
          theme: PostinoTheme.light(),
          home: MediaQuery(
            data: MediaQueryData(size: const Size(800, 600), disableAnimations: still),
            child: Center(
              child: SizedBox(
                width: 400,
                height: 516,
                child: PostinoTriageDeck(
                  cardKey: 1,
                  builder: (toward, {required armed}) => _card(toward, armed: armed, preview: preview),
                  actions: _actions,
                  onAct: (d) {
                    acted.add(d);
                    return goes;
                  },
                  onOpen: () => opened++,
                  onArmed: armed.add,
                  semanticLabel: 'scheda',
                ),
              ),
            ),
          ),
        ),
      );
    }

    final card = find.byType(PostinoTriageCard);
    // The card is 400 x 500: thresholds at 100 sideways and 100 up or down.
    for (final (offset, direction) in const [
      (Offset(-140, 10), PostinoTriageDirection.left),
      (Offset(140, 10), PostinoTriageDirection.right),
      (Offset(10, -140), PostinoTriageDirection.up),
      (Offset(10, 140), PostinoTriageDirection.down),
    ]) {
      testWidgets('a drag ${direction.name} past the threshold runs its Azione', (tester) async {
        await pump(tester);
        await tester.timedDragFrom(tester.getCenter(card), offset, const Duration(milliseconds: 200));
        expect(acted, [direction]);
        expect(armed, [direction, null]);
        await tester.pumpAndSettle();
      });
    }

    testWidgets('short of the threshold nothing runs and the card comes back', (tester) async {
      await pump(tester);
      final at = tester.getCenter(card);
      await tester.timedDragFrom(at, const Offset(-80, 0), const Duration(milliseconds: 200));
      await tester.pumpAndSettle();
      expect(acted, isEmpty);
      expect(opened, 0);
      expect(tester.getCenter(card), at);
    });

    testWidgets('an Azione that keeps the card brings it back', (tester) async {
      await pump(tester, goes: false);
      final at = tester.getCenter(card);
      await tester.timedDragFrom(at, const Offset(-200, 0), const Duration(milliseconds: 200));
      await tester.pumpAndSettle();
      expect(acted, [PostinoTriageDirection.left]);
      expect(tester.getCenter(card), at);
    });

    testWidgets('a long text scrolls instead of running the vertical Azioni', (tester) async {
      tester.view.physicalSize = const Size(800, 260);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await pump(tester, preview: 'Una riga lunga di testo. ' * 40);
      await tester.timedDragFrom(tester.getCenter(card), const Offset(0, -120), const Duration(milliseconds: 200));
      await tester.pumpAndSettle();
      expect(acted, isEmpty);
      expect(tester.state<ScrollableState>(find.byType(Scrollable).first).position.pixels, greaterThan(0));
    });

    testWidgets('with reduced motion the card neither tilts nor flies', (tester) async {
      await pump(tester, still: true);
      await tester.timedDragFrom(tester.getCenter(card), const Offset(-140, 0), const Duration(milliseconds: 200));
      await tester.pump();
      final box = tester.widget<AnimatedContainer>(
        find.ancestor(of: card, matching: find.byType(AnimatedContainer)).first,
      );
      expect((box.duration, box.transform), (Duration.zero, Matrix4.identity()));
    });

    testWidgets('a tap, Enter and the screen reader reach it', (tester) async {
      final semantics = tester.ensureSemantics();
      await pump(tester);
      await tester.pump();
      await tester.tap(card);
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      expect(opened, 2);
      expect(
        tester.getSemantics(find.byType(PostinoTriageDeck)),
        isSemantics(
          label: 'scheda',
          isButton: true,
          hasTapAction: true,
          customActions: [for (final a in _actions.values) CustomSemanticsAction(label: a.label)],
        ),
      );
      semantics.dispose();
    });
  });
}
