// The gate of the shortcuts: a list-only key (the arrows) moves only while the list says it has the focus.
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:postino/features/posta/presentation/posta_shortcuts.dart';

Future<List<int>> _moves(WidgetTester tester, ListCursor cursor, LogicalKeyboardKey key) async {
  final moves = <int>[];
  cursor.move = moves.add;
  final focus = FocusNode();
  addTearDown(focus.dispose);
  await tester.pumpWidget(
    PostaShortcuts(
      cursor: cursor,
      child: Focus(focusNode: focus, autofocus: true, child: const SizedBox()),
    ),
  );
  await tester.sendKeyEvent(key);
  return moves;
}

/// A cursor that writes down what the keys ask it, and the focus below the shortcuts.
Future<List<Object>> _listen(WidgetTester tester) async {
  final asked = <Object>[];
  final cursor = ListCursor()
    ..move = asked.add
    ..act = asked.add
    ..reportProblem = (() => asked.add(PostaAction.reportProblem))
    ..search = (() => asked.add(PostaAction.search))
    ..refresh = (() => asked.add(PostaAction.refresh))
    ..undo = (() => asked.add(PostaAction.undo));
  await tester.pumpWidget(
    PostaShortcuts(
      cursor: cursor,
      child: const Focus(autofocus: true, child: SizedBox()),
    ),
  );
  return asked;
}

void main() {
  for (final key in [LogicalKeyboardKey.arrowDown, LogicalKeyboardKey.arrowUp]) {
    testWidgets('${key.keyLabel} does nothing while the list does not say it has the focus', (tester) async {
      expect(await _moves(tester, ListCursor(), key), isEmpty, reason: 'no list plugged in');
    });
  }

  // One pump each: a second pumpWidget would not autofocus again, and an arrow without focus does nothing anyway.
  testWidgets('an arrow moves while the list has the focus', (tester) async {
    expect(await _moves(tester, ListCursor()..listFocused = () => true, LogicalKeyboardKey.arrowDown), [1]);
  });

  testWidgets('an arrow does nothing while the list says it has not the focus', (tester) async {
    expect(await _moves(tester, ListCursor()..listFocused = () => false, LogicalKeyboardKey.arrowDown), isEmpty);
  });

  testWidgets('j moves wherever the focus is', (tester) async {
    expect(await _moves(tester, ListCursor(), LogicalKeyboardKey.keyJ), [1]);
  });

  testWidgets('j held goes on moving', (tester) async {
    final asked = await _listen(tester);
    await tester.sendKeyDownEvent(LogicalKeyboardKey.keyJ);
    await tester.sendKeyRepeatEvent(LogicalKeyboardKey.keyJ);
    await tester.sendKeyRepeatEvent(LogicalKeyboardKey.keyJ);
    await tester.sendKeyUpEvent(LogicalKeyboardKey.keyJ);
    expect(asked, [1, 1, 1]);
  });

  for (final (key, modifier, character, action) in [
    (LogicalKeyboardKey.keyP, null, null, PostaAction.reportProblem),
    (LogicalKeyboardKey.keyE, null, null, PostaAction.archive),
    (LogicalKeyboardKey.digit3, null, '#', PostaAction.delete),
    (LogicalKeyboardKey.slash, null, '/', PostaAction.search),
    (LogicalKeyboardKey.keyS, null, null, PostaAction.star),
    (LogicalKeyboardKey.keyI, LogicalKeyboardKey.shiftLeft, null, PostaAction.markRead),
    (LogicalKeyboardKey.keyU, LogicalKeyboardKey.shiftLeft, null, PostaAction.markUnread),
    (LogicalKeyboardKey.keyB, null, null, PostaAction.snooze),
    (LogicalKeyboardKey.keyY, null, null, PostaAction.copyCode),
    (LogicalKeyboardKey.keyR, LogicalKeyboardKey.controlLeft, null, PostaAction.refresh),
    (LogicalKeyboardKey.keyZ, null, null, PostaAction.undo),
  ]) {
    testWidgets('${action.name}: its key held acts once, in the open Conversazione too', (tester) async {
      final asked = await _listen(tester);
      if (modifier != null) await tester.sendKeyDownEvent(modifier);
      await tester.sendKeyDownEvent(key, character: character);
      await tester.sendKeyRepeatEvent(key, character: character);
      await tester.sendKeyUpEvent(key);
      if (modifier != null) await tester.sendKeyUpEvent(modifier);
      expect(asked, [action]);
    });
  }

  for (final (name, modifiers) in [
    ('Option, as on the Italian layout of a Mac', [LogicalKeyboardKey.altLeft]),
    ('AltGr, which Windows sends as Ctrl+Alt', [LogicalKeyboardKey.controlLeft, LogicalKeyboardKey.altRight]),
  ]) {
    testWidgets('# typed with $name deletes', (tester) async {
      final asked = await _listen(tester);
      for (final m in modifiers) {
        await tester.sendKeyDownEvent(m);
      }
      await tester.sendKeyEvent(LogicalKeyboardKey.quote, character: '#');
      for (final m in modifiers) {
        await tester.sendKeyUpEvent(m);
      }
      expect(asked, [PostaAction.delete]);
    });
  }
}
