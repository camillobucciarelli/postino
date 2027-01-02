// The panel of the compositore in the app on desktop (#425), for the keyboard, the screen reader and the mouse: the
// focus, the keys, and what stays in reach around it (ADR 0014).
import 'dart:async';

// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart' show RenderSliverList;
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get_it/get_it.dart';
import 'package:postino/app/posta/posta_routes.dart';
import 'package:postino/core/domain/mail_sync.dart';
import 'package:postino/core/domain/message.dart';
import 'package:postino/design_system/design_system.dart';
import 'package:postino/features/posta/presentation/conversation_view.dart';
import 'package:postino/features/posta/presentation/message_list.dart';
import 'package:postino/features/posta/presentation/search_screen.dart';
import 'package:postino/main.dart';
import 'package:routefly/routefly.dart';

import '../../support/fake_mail_provider.dart';
import '../../support/open_draft.dart';
import '../../support/panel_steps.dart';

Finder get _fab => find.byType(PostinoFab);

/// What the app announces to the screen reader, collected from here on.
List<String> _announcements(WidgetTester tester) {
  final said = <String>[];
  tester.binding.defaultBinaryMessenger.setMockDecodedMessageHandler<Object?>(SystemChannels.accessibility, (m) async {
    if (m case {'type': 'announce', 'data': {'message': final String message}}) said.add(message);
    return null;
  });
  addTearDown(
    () =>
        tester.binding.defaultBinaryMessenger.setMockDecodedMessageHandler<Object?>(SystemChannels.accessibility, null),
  );
  return said;
}

void main() {
  group('the focus', () {
    onMac('goes in A of a new message and in the body of a reply', (tester) async {
      await start(tester);
      await tapOn(tester, find.text('Scrivi'));
      expect(focusIn<PostinoComposerField>()?.label, 'A');
      await reply(tester);
      expect(FocusManager.instance.primaryFocus?.debugLabel, 'Editor');
    });

    for (final (how, close) in <(String, Future<void> Function(WidgetTester))>[
      ('Chiudi', (t) => tapOn(t, command('Chiudi'))),
      ('Esc', (t) => press(t, LogicalKeyboardKey.escape)),
      ('Invia', (t) => tapOn(t, find.byTooltip('Invia'))),
    ]) {
      onMac('after $how goes back to the Conversazione it answers', (tester) async {
        await start(tester);
        await reply(tester);
        await close(tester);
        expect(panel.draft, isNull);
        expect(focusIn<ConversationView>()?.conversationId, 't');
      });
    }

    onMac('goes to the list when that Conversazione is no longer open', (tester) async {
      await start(tester);
      await reply(tester);
      await tapOn(tester, row('o1'));
      await tester.tap(editor);
      await tester.pump();
      await tapOn(tester, command('Chiudi'));
      expect(focusIn<MessageList>(), isNotNull);
    });

    onMac('of someone reading elsewhere stays there when the panel closes by itself', (tester) async {
      await start(tester);
      final sync = await holdSync();
      await write(tester, 'Saluti', to: 'ada@example.com');
      sync.send_ = Completer<void>();
      await tapOn(tester, find.byTooltip('Invia'));
      await tapOn(tester, row('o1'));
      final reading = FocusManager.instance.primaryFocus;
      expect(focusInPanel, isFalse);
      sync.send_!.complete();
      await settle(tester);
      expect(panel.draft, isNull);
      expect(FocusManager.instance.primaryFocus, same(reading));
    });

    onMac('goes to Ripristina of the bar, and back where it was', (tester) async {
      await start(tester);
      await write(tester, 'Saluti');
      await tapOn(tester, command('Riduci'));
      expect(FocusManager.instance.primaryFocus?.debugLabel, 'Ripristina');
      await press(tester, LogicalKeyboardKey.enter);
      expect(focusIn<PostinoComposerField>()?.label, 'Oggetto');
    });

    onMac('with Tab comes to the panel after the page; enlarged, it never leaves it', (tester) async {
      await start(tester);
      await write(tester, 'Saluti');
      await tapOn(tester, row('m1'));
      await settle(tester);
      expect(focusInPanel, isFalse);
      // Once in the panel, the rest of its stops are in a row, then the page again.
      final stops = <bool>[];
      for (var i = 0; i < 70; i++) {
        await tester.sendKeyEvent(LogicalKeyboardKey.tab);
        await tester.pump();
        stops.add(focusInPanel);
      }
      final first = stops.indexOf(true);
      expect(first, greaterThan(0), reason: 'the page comes first');
      final end = stops.indexOf(false, first);
      expect(end - first, greaterThan(5), reason: 'the whole panel in a row');

      // Maiusc+Tab from the first stop of the panel goes back to the last of the page.
      while (!focusInPanel) {
        await tester.sendKeyEvent(LogicalKeyboardKey.tab);
        await tester.pump();
      }
      await tester.sendKeyDownEvent(LogicalKeyboardKey.shift);
      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      await tester.sendKeyUpEvent(LogicalKeyboardKey.shift);
      await tester.pump();
      expect(focusInPanel, isFalse);

      await tapOn(tester, editor);
      await tapOn(tester, command('Ingrandisci'));
      for (var i = 0; i < 40; i++) {
        await tester.sendKeyEvent(LogicalKeyboardKey.tab);
        await tester.pump();
        expect(focusInPanel, isTrue);
      }
    });
  });

  group('the keys', () {
    onMac('Esc outside the panel closes the Conversazione, and the panel stays', (tester) async {
      await start(tester);
      await write(tester, 'Saluti');
      await tapOn(tester, row('m1'));
      await press(tester, LogicalKeyboardKey.escape);
      expect(find.byType(ConversationView), findsNothing);
      openInPanel();
    });

    onMac('Esc in the panel leaves the Conversazione and the Ricerca behind open', (tester) async {
      await start(tester);
      openSearch();
      await settle(tester);
      await tester.enterText(find.byType(EditableText).last, 'cena');
      await settle(tester);
      await settle(tester);
      await reply(tester);
      await press(tester, LogicalKeyboardKey.escape);
      expect(panel.draft, isNull);
      expect(find.byType(SearchScreen), findsOneWidget);
      expect(find.byType(ConversationView), findsOneWidget);
    });

    onMac('Esc closes the suggestions of A first, then the panel', (tester) async {
      await start(tester);
      await tapOn(tester, find.text('Scrivi'));
      await tester.enterText(field('A'), 'bruno');
      await settle(tester);
      await settle(tester);
      final suggestion = find.descendant(of: find.byType(PostinoSuggestions), matching: find.text('bruno@example.com'));
      expect(suggestion.hitTestable(), findsOneWidget);
      await press(tester, LogicalKeyboardKey.escape);
      expect(suggestion, findsNothing);
      openInPanel();
      await press(tester, LogicalKeyboardKey.escape);
      expect(panel.draft, isNull);
    });

    onMac('the single letters work outside the panel, and are text in it', (tester) async {
      await start(tester);
      await write(tester, 'Saluti');
      final id = panel.draft!.messageId;
      for (final key in [LogicalKeyboardKey.keyC, LogicalKeyboardKey.keyJ, LogicalKeyboardKey.keyR]) {
        await press(tester, key);
      }
      expect(openInPanel().messageId, id);
      expect(find.byType(ConversationView), findsNothing);

      await tapOn(tester, row('m1'));
      await press(tester, LogicalKeyboardKey.keyR);
      expect(openInPanel().from, 't');
    });

    onMac('the letters do nothing to the page behind an enlarged panel, whatever has the focus', (tester) async {
      await start(tester);
      final id = await write(tester, 'Saluti');
      await tapOn(tester, command('Ingrandisci'));
      // A control of the panel, not a text.
      Focus.of(tester.element(find.descendant(of: command('Ripristina'), matching: find.byType(PostinoIcon))))
          .requestFocus();
      await tester.pump();
      await press(tester, LogicalKeyboardKey.keyJ);
      expect(find.byType(ConversationView, skipOffstage: false), findsNothing);
      expect(openInPanel().messageId, id);
    });
  });

  group('around it', () {
    for (final size in [wide, smallest]) {
      onMac('at ${size.width.toInt()} px «Scrivi», the list and the bar of the Conversazione are in use', (
        tester,
      ) async {
        await start(tester, size: size);
        await write(tester, 'Saluti');
        expect(_fab.hitTestable(), findsOneWidget);
        await tapOn(tester, row('o1'));
        expect(find.byType(ConversationView), findsOneWidget);
        for (final key in ['reply', 'reply-all', 'forward']) {
          expect(find.byKey(ValueKey(key)).hitTestable(), findsOneWidget, reason: key);
        }
        openInPanel();
      });
    }

    // «Scrivi» free: in the middle and at its corners, and clear of the panel and of the bar on top of the list.
    void writeIsFree(WidgetTester tester, String when) {
      for (final at in const [Alignment.center, Alignment(0.9, 0), Alignment(-0.9, 0), Alignment(0, 0.9)]) {
        expect(_fab.hitTestable(at: at), findsOneWidget, reason: '$when, $at');
      }
      final fab = tester.getRect(_fab);
      expect(fab.overlaps(tester.getRect(surface)), isFalse, reason: when);
      expect(fab.top, greaterThanOrEqualTo(tester.getRect(find.byType(PostinoAppBar).first).bottom), reason: when);
    }

    for (final size in [smallest, const Size(1000, 700), const Size(1200, 800), wide]) {
      onMac('at ${size.width.toInt()} px «Scrivi» is free with the sidebar open and the list as wide as it gets', (
        tester,
      ) async {
        await start(tester, size: size);
        await write(tester, 'Saluti');
        writeIsFree(tester, 'at the start');
        final open = find.byTooltip('Apri la barra laterale');
        if (open.evaluate().isNotEmpty) await tapOn(tester, open);
        writeIsFree(tester, 'sidebar open');
        // By its top: the panel may cover the rest.
        final handle = tester.getRect(find.byType(PostinoResizeHandle)).topCenter + const Offset(0, 60);
        await tester.dragFrom(handle, const Offset(600, 0));
        await settle(tester);
        expect(tester.getSize(find.byType(MessageList)).width, size.width / 2);
        writeIsFree(tester, 'the list at its widest too');
        expect(tester.getSize(surface).width, greaterThanOrEqualTo(PostinoSize.panelWidthMin));
        await tapOn(tester, find.byTooltip('Chiudi la barra laterale'));
        writeIsFree(tester, 'sidebar closed');
      });
    }

    onMac('the panel narrows for the list while it is dragged, and widens back', (tester) async {
      await start(tester, size: const Size(1200, 800));
      await write(tester, 'Saluti');
      expect(tester.getSize(surface).width, 560);
      final drag = await tester.startGesture(tester.getCenter(find.byType(PostinoResizeHandle)));
      await drag.moveBy(const Offset(20, 0));
      await drag.moveBy(const Offset(200, 0));
      await settle(tester);
      expect(tester.getRect(surface).left, greaterThanOrEqualTo(tester.getRect(find.byType(MessageList)).right));
      expect(tester.getSize(surface).width, lessThan(560));
      await drag.moveBy(const Offset(-300, 0));
      await drag.up();
      await settle(tester);
      expect(tester.getSize(surface).width, 560);
    });

    onMac('the list of the Ricerca, over it, does not change the place of the panel', (tester) async {
      await start(tester, size: const Size(1200, 800));
      await write(tester, 'Saluti');
      await tester.drag(find.byType(PostinoResizeHandle), const Offset(200, 0));
      await settle(tester);
      final place = tester.getRect(surface);
      openSearch();
      await settle(tester);
      await tapOn(tester, find.byTooltip('Indietro').hitTestable().first);
      expect(find.byType(SearchScreen), findsNothing);
      expect(tester.getRect(surface), place);
      writeIsFree(tester, 'back from the Ricerca');
    });

    onMac('with the bar, the end of the list and of the Conversazione scroll over it', (tester) async {
      await start(tester, size: smallest, extra: 30);
      await write(tester, 'Saluti');
      await tapOn(tester, command('Riduci'));
      final top = tester.getRect(bar).top;
      final list = find.descendant(of: find.byType(MessageList), matching: find.byType(Scrollable)).first;
      await tester.drag(list, const Offset(0, -2000));
      await settle(tester);
      await settle(tester);
      final position = tester.state<ScrollableState>(list).position;
      expect(position.pixels, greaterThanOrEqualTo(position.maxScrollExtent));
      expect(position.maxScrollExtent, greaterThan(0));
      final last = tester.getRect(
        find.descendant(of: find.byType(MessageList), matching: find.byType(PostinoMessageTile)).last,
      );
      expect(last.bottom, lessThanOrEqualTo(top));
      expect(tester.getRect(_fab).bottom, lessThanOrEqualTo(top));
    });

    /// Scrolls the list around [inside] to its end, and says where its last child ends.
    Future<double> endOf(WidgetTester tester, Finder inside) async {
      final list = find.descendant(of: inside, matching: find.byType(ListView)).first;
      final scrollable = find.descendant(of: list, matching: find.byType(Scrollable)).first;
      // By its edge: the middle may be under something.
      await tester.dragFrom(tester.getTopLeft(list) + const Offset(30, 150), const Offset(0, -6000));
      await settle(tester);
      await settle(tester);
      final position = tester.state<ScrollableState>(scrollable).position;
      expect(position.maxScrollExtent, greaterThan(0));
      expect(position.pixels, position.maxScrollExtent);
      final sliver = tester.renderObject<RenderSliverList>(
        find.descendant(of: list, matching: find.byType(SliverList), skipOffstage: false),
      );
      return sliver.lastChild!.localToGlobal(sliver.lastChild!.size.bottomLeft(Offset.zero)).dy;
    }

    onMac('with the bar, the end of a Conversazione scrolls over it', (tester) async {
      await start(tester, size: smallest);
      gmail
        ..bodies['z1'] = MessageBody([for (var i = 0; i < 80; i++) 'Riga $i'].join('\n'), BodyKind.testo)
        ..deliver(msg('z1', conversationId: 'z', subject: 'Lungo', date: DateTime.utc(2026, 10, 3), isRead: true));
      unawaited(GetIt.I<MailSync>().syncAll());
      await settle(tester);
      await write(tester, 'Saluti');
      await tapOn(tester, command('Riduci'));
      await tapOn(tester, row('z1'));
      expect(await endOf(tester, find.byType(ConversationView)), lessThanOrEqualTo(tester.getRect(bar).top));
    });

    onMac('with the bar, the end of the Impostazioni scrolls over it', (tester) async {
      await start(tester, size: smallest);
      await write(tester, 'Saluti');
      await tapOn(tester, command('Riduci'));
      unawaited(Routefly.push<void>(routePaths.impostazioni.path));
      await settle(tester);
      await settle(tester);
      expect(await endOf(tester, find.byType(PostinoSettingsPage)), lessThanOrEqualTo(tester.getRect(bar).top));
    });

    onMac('a dialog of the app covers it', (tester) async {
      await start(tester);
      await write(tester, 'Saluti');
      await tapOn(tester, row('m1'));
      await press(tester, LogicalKeyboardKey.keyL);
      expect(find.byType(PostinoLabelPicker).hitTestable(), findsOneWidget);
      expect(editor.hitTestable(), findsNothing);
      await press(tester, LogicalKeyboardKey.escape);
      expect(find.byType(PostinoLabelPicker), findsNothing);
      openInPanel();
    });

    onMac('a dialog of a page goes with its page, as when a notification opens another', (tester) async {
      await start(tester);
      openSearch();
      await settle(tester);
      final page = tester.element(find.byType(SearchScreen));
      var answered = false;
      unawaited(
        showPostinoDialog<bool>(
          page,
          title: 'Della Ricerca',
          child: Builder(
            builder: (context) => TextButton(
              onPressed: () => unawaited(showPostinoDialog<bool>(context, title: 'Sopra', child: const SizedBox())),
              child: const Text('Apri'),
            ),
          ),
        ).then((_) => answered = true),
      );
      await settle(tester);
      await tapOn(tester, find.text('Apri'));
      expect(find.text('Sopra').hitTestable(), findsOneWidget);
      openConversation('a1', 't');
      await settle(tester);
      expect(find.text('Sopra'), findsNothing);
      expect(find.text('Della Ricerca'), findsNothing);
      expect(answered, isTrue);
      expect(find.byType(ConversationView).hitTestable(), findsOneWidget);
    });

    onMac('a dialog that closes twice does not take the app away', (tester) async {
      await start(tester);
      await write(tester, 'Saluti');
      late BuildContext dialog;
      unawaited(
        showPostinoDialog<void>(
          tester.element(find.byType(MessageList)),
          title: 'Dialogo',
          child: Builder(
            builder: (context) {
              dialog = context;
              return const SizedBox();
            },
          ),
        ),
      );
      await settle(tester);
      Navigator.of(dialog).pop();
      Navigator.of(dialog).pop();
      await settle(tester);
      expect(find.text('Dialogo'), findsNothing);
      expect(row('m1'), findsOneWidget);
      openInPanel();
      await tapOn(tester, row('m1'));
      expect(find.byType(ConversationView), findsOneWidget);
    });

    onMac('the Accounts of Da and the link of the editor open over it; their Esc leaves it open', (tester) async {
      await start(tester);
      await tapOn(tester, find.text('Scrivi'));
      await tapOn(tester, find.byType(PostinoSenderPicker));
      final other = find.widgetWithText(MenuItemButton, 'b1@example.com');
      expect(other.hitTestable(), findsOneWidget);
      await press(tester, LogicalKeyboardKey.escape);
      expect(other.hitTestable(), findsNothing);
      openInPanel();
      expect(focusInPanel, isTrue);

      await tester.tap(editor);
      await tester.pump();
      await tester.sendKeyDownEvent(LogicalKeyboardKey.meta);
      await tester.sendKeyEvent(LogicalKeyboardKey.keyK);
      await tester.sendKeyUpEvent(LogicalKeyboardKey.meta);
      await settle(tester);
      expect(find.text('Indirizzo del link'), findsWidgets);
      expect(find.text('Inserisci').hitTestable(), findsOneWidget);
      await press(tester, LogicalKeyboardKey.escape);
      expect(find.text('Indirizzo del link'), findsNothing);
      openInPanel();
    });
  });

  group('the screen reader', () {
    onMac('finds a region with a name and its commands, each at least 48 dp', (tester) async {
      await start(tester);
      await write(tester, 'Saluti');
      expect(find.bySemanticsLabel('Composizione'), findsOneWidget);
      for (final labels in [
        ['Invia', 'Allega file', 'Riduci', 'Ingrandisci', 'Chiudi'],
        ['Ripristina', 'Ingrandisci', 'Chiudi'],
      ]) {
        for (final label in labels) {
          final size = tester.getSize(find.ancestor(of: command(label), matching: find.byType(PostinoIconButton)));
          expect(size.shortestSide, greaterThanOrEqualTo(48), reason: label);
        }
        if (labels.first == 'Invia') await tapOn(tester, command('Riduci'));
      }
      expect(find.bySemanticsLabel('Composizione'), findsOneWidget);
    });

    onMac('hears Riduci, Ripristina and Ingrandisci', (tester) async {
      await start(tester);
      await write(tester, 'Saluti');
      final said = _announcements(tester);
      await tapOn(tester, command('Riduci'));
      await tapOn(tester, command('Ripristina'));
      await tapOn(tester, command('Ingrandisci'));
      expect(said, ['Composizione ridotta', 'Composizione ripristinata', 'Composizione ingrandita']);
    });

    onMac('does not read the message while reduced, nor the page while enlarged', (tester) async {
      await start(tester);
      await write(tester, 'Saluti');
      List<String> spoken() => [
        for (final n in tester.semantics.simulatedAccessibilityTraversal()) '${n.label} ${n.tooltip}',
      ];
      expect(spoken(), contains(contains('Corpo del messaggio')));
      expect(spoken(), contains(contains('Letti, 1 conversazione')));
      await tapOn(tester, command('Ingrandisci'));
      expect(spoken(), isNot(contains(contains('Letti, 1 conversazione'))));
      await tapOn(tester, command('Ripristina'));
      await tapOn(tester, command('Riduci'));
      expect(spoken(), isNot(contains(contains('Corpo del messaggio'))));
      expect(spoken(), contains(contains('Letti, 1 conversazione')));
    });
  });

  onMac('with text at 200% nothing overflows, in the smallest window too', (tester) async {
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await start(tester, size: smallest);
    await tapOn(tester, _fab);
    await tester.enterText(field('Oggetto'), 'Un oggetto molto lungo che non sta in una riga della barra');
    await settle(tester);
    expect(tester.takeException(), isNull);
    await tapOn(tester, command('Riduci'));
    expect(tester.takeException(), isNull);
    expect(command('Chiudi').hitTestable(), findsOneWidget);
    await tapOn(tester, command('Ingrandisci'));
    expect(tester.takeException(), isNull);
    expect(editor, findsOneWidget);
  });
}
