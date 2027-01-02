// The panel over the pages (#425): where it sits, what stays in use under it, and what its content keeps.
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:postino/design_system/design_system.dart';

const _wide = Size(1600, 900);

PostinoPanelGeometry _geometry(Size window, [PostinoPanelSize size = PostinoPanelSize.normal]) =>
    PostinoPanelGeometry(window: window, size: size, barHeight: 56);

/// The pages in a Navigator of their own, as the app's, under a root one.
class const _Host() extends StatefulWidget {
  @override
  State<_Host> createState() => _HostState();
}

class _HostState() extends State<_Host> {
  final focus = FocusScopeNode();
  final pagesFocus = FocusNode(canRequestFocus: false, skipTraversal: true);
  final pages = GlobalKey<NavigatorState>();
  final text = TextEditingController();
  PostinoPanelSize? size;
  int closed = 0;
  int clicked = 0;

  void show(PostinoPanelSize? s) => setState(() => size = s);

  @override
  Widget build(BuildContext context) => PostinoPanelLayout(
    label: 'Composizione',
    focusNode: focus,
    pagesFocusNode: pagesFocus,
    size: size ?? PostinoPanelSize.normal,
    onClose: () => closed++,
    panel: size == null
        ? null
        : Scaffold(
            body: Column(
              children: [
                TextField(key: const ValueKey('field'), controller: text),
                Builder(
                  builder: (context) => TextButton(
                    onPressed: () => showDialog<void>(context: context, builder: (_) => const Text('del pannello')),
                    child: const Text('Link'),
                  ),
                ),
              ],
            ),
          ),
    bar: PostinoPanelBar(
      title: 'Cena',
      actions: [PostinoIconButton(icon: PostinoIcons.chevronUp, label: 'Ripristina', onPressed: () {})],
    ),
    child: Navigator(
      key: pages,
      onGenerateRoute: (_) => MaterialPageRoute<void>(
        builder: (context) => PostinoSnackbarHost(
          child: Scaffold(
            floatingActionButton: PostinoFab(label: 'Scrivi', icon: PostinoIcons.pencil, onPressed: () {}),
            body: Column(
              children: [
                Align(
                  alignment: Alignment.topRight,
                  child: PostinoMenu(
                    label: 'Altre azioni',
                    items: [for (var i = 0; i < 8; i++) PostinoMenuItem(label: 'Voce $i', onPressed: () => clicked++)],
                  ),
                ),
                TextButton(onPressed: () => clicked++, child: const Text('Pagina')),
              ],
            ),
          ),
        ),
      ),
    ),
  );
}

Future<_HostState> _pump(WidgetTester tester, {Size size = _wide, PostinoPanelSize? panel}) async {
  tester.view
    ..physicalSize = size
    ..devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(MaterialApp(theme: PostinoTheme.light(), home: const _Host()));
  final host = tester.state<_HostState>(find.byType(_Host))..show(panel);
  await tester.pumpAndSettle();
  return host;
}

Finder get _panel => find.byKey(const ValueKey('panel'));
Finder get _field => find.byKey(const ValueKey('field'));

void _snackbar(WidgetTester tester) => PostinoSnackbar.show(
  tester.element(find.byType(_Host)),
  message: 'Archiviata',
  actionLabel: 'Annulla',
  onAction: () {},
);

void main() {
  group('the geometry', () {
    test('sits in the bottom right corner, 560 x 600', () {
      expect(_geometry(_wide).panel, const Rect.fromLTRB(1600 - 16 - 560, 900 - 16 - 600, 1584, 884));
    });

    test('in the smallest window leaves the bar on top, a snackbar and «Scrivi» free', () {
      final r = _geometry(const Size(900, 600)).panel;
      expect(r.top, 120);
      expect(r.left, greaterThanOrEqualTo(PostinoSize.sidebarCollapsedWidth + PostinoSize.listWidth));
      expect(r.width, greaterThanOrEqualTo(PostinoSize.panelWidthMin));
    });

    test('with the sidebar extended (from 1440) the list stays free too', () {
      expect(
        _geometry(const Size(1440, 900)).panel.left,
        greaterThan(PostinoSize.sidebarWidth + PostinoSize.listWidth),
      );
    });

    test('narrows beside the sidebar and the list as they are shown, down to 400; then «Scrivi» goes over it', () {
      PostinoPanelGeometry shown(double sidebar, double list, [PostinoPanelSize size = PostinoPanelSize.normal]) =>
          PostinoPanelGeometry(window: const Size(1200, 800), size: size, barHeight: 56, sidebar: sidebar, list: list);
      expect((shown(72, 380).panel.width, shown(72, 380).fabLift), (560, 0));
      expect((shown(72, 600).panel.width, shown(72, 600).fabLift), (1200 - 672 - 32, 0));
      expect((shown(280, 488).panel.width, shown(280, 488).fabLift), (400, 0));
      final over = shown(280, 489);
      expect(over.panel.width, 400);
      expect(over.fabLift, over.panel.height + 8);
      for (final size in [PostinoPanelSize.reduced, PostinoPanelSize.enlarged]) {
        expect(shown(280, 600, size).fabLift, 0, reason: '$size: over its bar, or hidden');
      }
    });

    test('never goes over the window less its margins', () {
      for (final window in const [Size(900, 200), Size(900, 600), Size(1036, 700), Size(3000, 2000)]) {
        final inside = (Offset.zero & window).deflate(16);
        final r = _geometry(window).panel;
        expect(inside.contains(r.topLeft), isTrue, reason: '$window: $r');
        expect(r.bottomRight, inside.bottomRight);
      }
    });

    test('below 900 it fills the window, but for the bar', () {
      const window = Size(899, 700);
      expect(_geometry(window).panel, Offset.zero & window);
      expect(_geometry(window).covers, isTrue);
      expect(_geometry(window, PostinoPanelSize.reduced).covers, isFalse);
    });

    test('enlarged it takes the window less a margin', () {
      final g = _geometry(_wide, PostinoPanelSize.enlarged);
      expect(g.panel, (Offset.zero & _wide).deflate(24));
      expect(g.covers, isTrue);
    });
  });

  testWidgets('across every size and width the text, the cursor and the focus stay', (tester) async {
    final host = await _pump(tester, panel: PostinoPanelSize.normal);
    await tester.enterText(_field, 'Ciao Ada');
    host.text.selection = const TextSelection.collapsed(offset: 4);
    final state = tester.state(_field);
    for (final size in [PostinoPanelSize.enlarged, PostinoPanelSize.normal]) {
      host.show(size);
      await tester.pumpAndSettle();
      expect(tester.state(_field), same(state), reason: '$size');
      expect(host.focus.hasFocus, isTrue, reason: '$size');
    }
    tester.view.physicalSize = const Size(700, 900);
    await tester.pumpAndSettle();
    expect(tester.getRect(_panel), const Rect.fromLTWH(0, 0, 700, 900));
    expect(tester.state(_field), same(state));
    tester.view.physicalSize = _wide;
    host.show(PostinoPanelSize.reduced);
    await tester.pumpAndSettle();
    host.show(PostinoPanelSize.normal);
    await tester.pumpAndSettle();
    expect(tester.state(_field), same(state));
    expect(host.text.text, 'Ciao Ada');
    expect(host.text.selection, const TextSelection.collapsed(offset: 4));
  });

  testWidgets('reduced, its content is out of sight, of the focus and of the screen reader', (tester) async {
    final semantics = tester.ensureSemantics();
    final host = await _pump(tester, panel: PostinoPanelSize.normal);
    await tester.tap(_field);
    await tester.pump();
    expect(find.bySemanticsLabel('Link'), findsOneWidget);
    host.show(PostinoPanelSize.reduced);
    await tester.pumpAndSettle();
    expect(_field, findsNothing);
    expect(find.bySemanticsLabel('Link'), findsNothing);
    expect(find.text('Cena'), findsOneWidget);
    for (var i = 0; i < 12; i++) {
      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      await tester.pump();
      final at = FocusManager.instance.primaryFocus?.context;
      expect(at?.findAncestorWidgetOfExactType<PostinoPanelSurface>()?.child, isNot(isA<Scaffold>()));
    }
    semantics.dispose();
  });

  testWidgets('it is a region with a name, panel and bar', (tester) async {
    final semantics = tester.ensureSemantics();
    final host = await _pump(tester, panel: PostinoPanelSize.normal);
    expect(find.bySemanticsLabel('Composizione'), findsOneWidget);
    host.show(PostinoPanelSize.reduced);
    await tester.pumpAndSettle();
    expect(find.bySemanticsLabel('Composizione'), findsOneWidget);
    semantics.dispose();
  });

  testWidgets('a click outside reaches the page, without closing the panel', (tester) async {
    final host = await _pump(tester, panel: PostinoPanelSize.normal);
    await tester.tap(find.text('Pagina'));
    expect((host.clicked, host.closed), (1, 0));
    expect(_panel, findsOneWidget);
  });

  testWidgets('Tab enters the panel after the page, and goes on to the page', (tester) async {
    final host = await _pump(tester, panel: PostinoPanelSize.normal);
    Focus.of(tester.element(find.text('Pagina'))).requestFocus();
    await tester.pump();
    final seen = <bool>[];
    for (var i = 0; i < 8; i++) {
      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      await tester.pump();
      seen.add(host.focus.hasFocus);
    }
    // «Scrivi», then the panel, then the page again.
    expect(seen.first, isFalse);
    expect(seen.skip(1).take(2), [true, true]);
    expect(seen.skip(3), contains(false));
  });

  testWidgets('enlarged, Tab and clicks never reach the page', (tester) async {
    final host = await _pump(tester, panel: PostinoPanelSize.enlarged);
    await tester.tap(_field);
    for (var i = 0; i < 6; i++) {
      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      await tester.pump();
      expect(host.focus.hasFocus, isTrue);
    }
    await tester.tapAt(const Offset(5, 5));
    await tester.tapAt(tester.getCenter(find.text('Pagina')));
    expect((host.clicked, host.closed), (0, 0));
  });

  testWidgets('Esc closes it only with the focus in it', (tester) async {
    final host = await _pump(tester, panel: PostinoPanelSize.normal);
    Focus.of(tester.element(find.text('Pagina'))).requestFocus();
    await tester.pump();
    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    expect(host.closed, 0);
    await tester.tap(_field);
    await tester.pump();
    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    expect(host.closed, 1);
  });

  for (final (name, size, panel) in [
    ('beside the panel in a wide window', _wide, PostinoPanelSize.normal),
    ('above it in the smallest one', const Size(900, 600), PostinoPanelSize.normal),
    ('over it when it is enlarged', _wide, PostinoPanelSize.enlarged),
    ('over it when it fills the window', const Size(700, 700), PostinoPanelSize.normal),
    ('above its bar', _wide, PostinoPanelSize.reduced),
  ]) {
    testWidgets('a snackbar shows $name, never under', (tester) async {
      await _pump(tester, size: size, panel: panel);
      _snackbar(tester);
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));
      final action = find.text('Annulla').hitTestable();
      expect(action, findsOneWidget);
      expect(find.text('Archiviata').hitTestable(), findsOneWidget);
      if (!_geometry(size, panel).covers) {
        final over = panel == PostinoPanelSize.reduced ? find.byType(PostinoPanelBar) : _panel;
        final bar = find.ancestor(of: find.byType(PostinoSnackbar), matching: find.byType(Material)).first;
        expect(tester.getRect(bar).overlaps(tester.getRect(over)), isFalse);
      }
    });
  }

  testWidgets('with text at 200% a snackbar still fits above the panel of the smallest window', (tester) async {
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await _pump(tester, size: const Size(900, 600), panel: PostinoPanelSize.normal);
    _snackbar(tester);
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    expect(find.text('Annulla').hitTestable(), findsOneWidget);
  });

  testWidgets('reduced, «Scrivi» stands over the bar', (tester) async {
    final host = await _pump(tester, panel: PostinoPanelSize.reduced);
    expect(tester.getRect(find.byType(PostinoFab)).bottom, lessThan(tester.getRect(find.byType(PostinoPanelBar)).top));
    host.show(null);
    await tester.pumpAndSettle();
    expect(tester.getRect(find.byType(PostinoFab)).bottom, 900 - 16);
  });

  testWidgets('a dialog of the page, one of the panel and a menu of the page show over the panel', (tester) async {
    await _pump(tester, panel: PostinoPanelSize.normal, size: const Size(900, 600));
    final page = tester.element(find.text('Pagina'));
    showPostinoDialog<void>(page, title: 'Della pagina', child: const SizedBox(height: 400)).ignore();
    await tester.pumpAndSettle();
    expect(find.text('Della pagina').hitTestable(), findsOneWidget);
    expect(_field.hitTestable(), findsNothing, reason: 'the barrier covers the panel');
    Navigator.of(tester.element(find.text('Della pagina'))).pop();
    await tester.pumpAndSettle();

    await tester.tap(find.text('Link'));
    await tester.pumpAndSettle();
    expect(find.text('del pannello').hitTestable(), findsOneWidget);
    Navigator.of(tester.element(find.text('del pannello'))).pop();
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('Altre azioni'));
    await tester.pumpAndSettle();
    for (var i = 0; i < 8; i++) {
      expect(find.text('Voce $i').hitTestable(), findsOneWidget, reason: 'the whole menu, over the panel');
    }
  });

  testWidgets('the page knows when a dialog over the panel covers it', (tester) async {
    await _pump(tester);
    final page = tester.element(find.text('Pagina'));
    expect(PostinoPanelScope.inFront(page), isTrue);
    showPostinoDialog<void>(page, title: 'Della pagina', child: const SizedBox()).ignore();
    await tester.pumpAndSettle();
    expect(PostinoPanelScope.inFront(page), isFalse);
  });
}
