// Where a message is written (#425): on desktop every way in opens the panel over the page, which stays; on iOS and
// Android it is a page, as ever. The Sessione di smistamento has it over its page everywhere.
import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:postino/app/posta/conversation_over.dart';
import 'package:postino/app/posta/posta_routes.dart';
import 'package:postino/app/posta/report_problem_over.dart';
import 'package:postino/app/route_paths.dart';
import 'package:postino/core/domain/message.dart' show draftLabelId;
import 'package:postino/design_system/design_system.dart';
import 'package:postino/features/posta/domain/inbox_sections.dart';
import 'package:postino/features/posta/presentation/conversation_view.dart';
import 'package:postino/features/posta/presentation/inbox_section_screen.dart';
import 'package:postino/features/posta/presentation/search_screen.dart';
import 'package:postino/features/posta/presentation/triage_screen.dart';
import 'package:postino/main.dart';
import 'package:routefly/routefly.dart';

import '../../support/fake_mail_provider.dart';
import '../../support/open_draft.dart';
import '../../support/panel_steps.dart';

Future<void> _search(WidgetTester tester) async {
  openSearch();
  await settle(tester);
  await tester.enterText(find.byType(EditableText).last, 'cena');
  await settle(tester);
  await settle(tester);
}

/// Each way to a message, from the Posta, and the page that must still be behind.
final _ways = <String, (Future<void> Function(WidgetTester), Finder)>{
  '«Scrivi»': ((t) => tapOn(t, find.text('Scrivi')), find.byType(PostinoMessageList)),
  'the key c': (
    (t) async {
      await tapOn(t, row('m1'));
      await press(t, LogicalKeyboardKey.keyC);
    },
    find.byType(ConversationView),
  ),
  'Rispondi': (reply, find.byType(ConversationView)),
  'Inoltra': (
    (t) async {
      await tapOn(t, row('m1'));
      await tapOn(t, find.byKey(const ValueKey('forward')));
    },
    find.byType(ConversationView),
  ),
  'Rispondi in the Ricerca': (
    (t) async {
      await _search(t);
      await reply(t);
    },
    find.byType(SearchScreen),
  ),
  'Rispondi in a Sezione': (
    (t) async {
      openSection(InboxSection.starred);
      await settle(t);
      await tapOn(t, row('m1').last);
      await tapOn(t, find.byKey(const ValueKey('reply')));
    },
    find.byType(InboxSectionScreen),
  ),
  'Rispondi in a Conversazione alone': (
    (t) async {
      unawaited(openConversationOver(t.element(find.byType(PostinoMessageList)), 'a1', 't'));
      await settle(t);
      await tapOn(t, find.byKey(const ValueKey('reply')));
    },
    find.byType(ConversationView),
  ),
  'Segnala un problema': (
    (t) async {
      unawaited(reportProblemOver(t.element(find.byType(PostinoMessageList))));
      await settle(t);
    },
    find.byType(PostinoMessageList),
  ),
};

void main() {
  for (final platform in [TargetPlatform.macOS, TargetPlatform.windows, TargetPlatform.linux]) {
    for (final MapEntry(key: way, value: (go, behind)) in _ways.entries) {
      onPlatform(platform, 'on ${platform.name} $way opens the panel, and the page stays', (tester) async {
        await start(tester);
        await go(tester);
        openInPanel();
        expect(surface, findsOneWidget);
        expect(behind.hitTestable(at: const Alignment(-0.9, 0)), findsWidgets);
      });
    }
  }

  for (final platform in [TargetPlatform.android, TargetPlatform.iOS]) {
    for (final size in [wide, const Size(390, 844)]) {
      for (final way in ['«Scrivi»', 'Rispondi', 'Rispondi in the Ricerca', 'Segnala un problema']) {
        onPlatform(platform, 'on ${platform.name} at ${size.width.toInt()} px $way opens a page, no panel', (
          tester,
        ) async {
          await start(tester, size: size);
          await _ways[way]!.$1(tester);
          expect(composer, findsOneWidget);
          expect(panel.draft, isNull);
          expect(find.byType(PostinoPanelLayout), findsNothing);
          expect(find.byType(PostinoPanelSurface), findsNothing);
          for (final label in ['Riduci', 'Ingrandisci']) {
            expect(find.byTooltip(label), findsNothing);
          }
          // Over the Ricerca and the page of a report it is a page of its own; from the Posta, its address.
          final over = way == 'Rispondi in the Ricerca' || way == 'Segnala un problema';
          expect(Routefly.currentUri.pathSegments.contains('bozza'), !over);
        });
      }
    }
  }

  onMac('the address of a Bozza opens it in the panel, over its list', (tester) async {
    await start(tester);
    final id = await write(tester, 'Saluti');
    await tapOn(tester, command('Chiudi'));
    await tapOn(tester, row('m1'));
    unawaited(Routefly.navigate(draftPath('a1', id)));
    await settle(tester);
    expect(openInPanel().messageId, id);
    expect(fieldText(tester, 'Oggetto'), 'Saluti');
    expect(Routefly.currentUri.path, routePaths.posta.path);
    expect(row('m1'), findsOneWidget);
  });

  onMac('a row of the Bozze opens in the panel; the arrows only move, Enter opens', (tester) async {
    await start(tester);
    await write(tester, 'Prima');
    await tapOn(tester, command('Chiudi'));
    await write(tester, 'Seconda');
    await tapOn(tester, command('Chiudi'));
    unawaited(Routefly.navigate(labelPath('a1', draftLabelId)));
    await settle(tester);
    await tapOn(tester, find.text('Prima'));
    openInPanel();
    expect(fieldText(tester, 'Oggetto'), 'Prima');
    await tapOn(tester, command('Chiudi'));
    expect(focusIn<PostinoMessageTile>(), isNotNull, reason: 'back on the row');
    await press(tester, LogicalKeyboardKey.arrowUp);
    await press(tester, LogicalKeyboardKey.arrowDown);
    expect(panel.draft, isNull);
    await press(tester, LogicalKeyboardKey.enter);
    openInPanel();
  });

  onMac('in the Sessione di smistamento the composer covers the page; the Bozza of the panel is saved first', (
    tester,
  ) async {
    await start(tester);
    gmail.deliver(
      msg('n1', conversationId: 'n', from: 'dino@example.com', to: ['a1@example.com'], subject: 'Da smistare'),
    );
    await write(tester, 'Saluti');
    openTriage();
    await settle(tester);
    expect(openInPanel(), isNotNull, reason: 'it outlives the page');
    await tapOn(tester, find.byKey(const ValueKey('triage-reply')));
    expect(panel.draft, isNull);
    expect(surface, findsNothing);
    expect(tester.getSize(find.ancestor(of: composer, matching: find.byType(PostinoSinglePaneLayout)).first), wide);
    expect(find.byTooltip('Riduci'), findsNothing);
    expect(notice('Bozza salvata'), findsOneWidget);
    await press(tester, LogicalKeyboardKey.escape);
    await settle(tester);
    expect(composer, findsNothing);
    expect(find.byType(TriageScreen), findsOneWidget);
  });
}
