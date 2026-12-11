// Tab order of the Posta screen (#401, ADR 0014): bar before body at every width; the list covered by an open
// Conversazione (single pane) is out of the Tab cycle.
import 'dart:async';

// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:postino/design_system/tokens/postino_metrics.dart';
import 'package:postino/features/posta/presentation/conversation_view.dart';
import 'package:postino/i18n/strings.g.dart';
import 'package:postino/main.dart';
import 'package:routefly/routefly.dart';

import '../../../support/fake_mail_provider.dart';
import '../../../support/harness.dart';

Future<void> _start(WidgetTester tester, double width) async {
  tester.view
    ..physicalSize = Size(width, 900)
    ..devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final h = await Harness.create();
  final p = await h.addAccount('a1');
  for (var i = 1; i <= 3; i++) {
    p.deliver(
      msg('m$i', subject: 'Fattura $i', date: DateTime.utc(2026, 10, 1, 9, i), conversationId: 't$i', isRead: true),
    );
  }
  LocaleSettings.setLocaleSync(AppLocale.it);
  await tester.pumpWidget(TranslationProvider(child: const PostinoApp()));
  unawaited(Routefly.navigate(routePaths.posta.path));
  await tester.pumpAndSettle();
}

String _text(FocusNode n) {
  String? text;
  void visit(Element e) {
    if (text != null) return;
    final w = e.widget;
    if (w is Text) text = w.data;
    e.visitChildren(visit);
  }

  n.context?.visitChildElements(visit);
  return text ?? '';
}

/// Where the focused node sits, by role: drawer, bar, row, FAB, handle (or the Conversazione's own stops).
String _stop(FocusNode n, double width) {
  if (n.debugLabel == 'PostinoResizeHandle') return 'handle';
  final r = n.rect;
  if (r.left < 0 || r.right > width || r.top < 0 || r.bottom > 900) return 'offscreen';
  if (_text(n) == t.composizione.write) return 'fab';
  if (width >= PostinoSize.breakpointListDetail && r.right <= PostinoSize.drawerWidth && r.top >= 60) return 'drawer';
  if (r.top < 60) return 'bar';
  return 'row';
}

/// Whether the node lives inside the open Conversazione (and not in the list it covers).
bool _inConversation(FocusNode n) {
  var inside = false;
  n.context?.visitAncestorElements((e) {
    if (e.widget is ConversationView) inside = true;
    return !inside;
  });
  return inside;
}

/// The Tab stops of one full cycle, collapsed so consecutive repeats read as one (many rows or drawer entries).
Future<List<String>> _cycle(WidgetTester tester, double width) async {
  final stops = <String>[];
  FocusManager.instance.primaryFocus?.unfocus();
  await tester.pump();
  for (var i = 0; i < 40; i++) {
    await tester.sendKeyEvent(LogicalKeyboardKey.tab);
    await tester.pump();
    final f = FocusManager.instance.primaryFocus!;
    final s = _stop(f, width);
    if (stops.isEmpty || stops.last != s) stops.add(s);
  }
  return stops;
}

void main() {
  for (final (width, expected) in [
    (390.0, ['bar', 'row', 'fab']),
    (780.0, ['bar', 'row', 'fab']),
  ]) {
    testWidgets('list at ${width.round()}: bar, rows, FAB, then around', (tester) async {
      await _start(tester, width);
      final stops = await _cycle(tester, width);
      expect(stops.take(3), expected);
      expect(stops[3], 'bar');
    });
  }

  testWidgets('list at 1600: drawer, bar, rows, FAB, resize handle, then around', (tester) async {
    await _start(tester, 1600);
    final stops = await _cycle(tester, 1600);
    expect(stops.take(5), ['drawer', 'bar', 'row', 'fab', 'handle']);
    expect(stops[5], 'drawer');
  });

  testWidgets('390 with a Conversazione open: Tab never reaches the covered list and cycles', (tester) async {
    await _start(tester, 390);
    await tester.tap(find.byKey(const ValueKey('row-a1-m3')));
    await tester.pumpAndSettle();
    FocusManager.instance.primaryFocus?.unfocus();
    await tester.pump();
    final seen = <Rect>[];
    for (var i = 0; i < 30; i++) {
      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      await tester.pump();
      final f = FocusManager.instance.primaryFocus!;
      expect(_stop(f, 390), isNot('offscreen'), reason: 'stop $i at ${f.rect}');
      expect(_text(f), isNot(t.composizione.write), reason: 'the list FAB at stop $i');
      expect(_inConversation(f), isTrue, reason: 'stop $i at ${f.rect} is outside the Conversazione');
      seen.add(f.rect);
    }
    expect(seen.skip(1).contains(seen.first), isTrue, reason: 'the cycle restarts inside the Conversazione');
    expect(find.byKey(const ValueKey('row-a1-m3')).hitTestable(), findsNothing);
  });
}
