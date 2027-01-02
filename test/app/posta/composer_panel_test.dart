// The panel of the compositore in the app on desktop (#425): what it keeps, one message in the place of another, and
// the sends.
import 'dart:async';

// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_quill/flutter_quill.dart' show ChangeSource;
import 'package:flutter_test/flutter_test.dart';
import 'package:get_it/get_it.dart';
import 'package:postino/app/posta/posta_routes.dart';
import 'package:postino/app/route_paths.dart';
import 'package:postino/core/domain/accounts_repository.dart';
import 'package:postino/core/domain/platform_services.dart' show PickedFile;
import 'package:postino/core/domain/result.dart';
import 'package:postino/design_system/design_system.dart';
import 'package:postino/features/posta/domain/inbox_sections.dart';
import 'package:postino/features/posta/presentation/conversation_view.dart';
import 'package:postino/features/posta/presentation/inbox_section_screen.dart';
import 'package:postino/features/posta/presentation/search_screen.dart';
import 'package:postino/main.dart';
import 'package:routefly/routefly.dart';

import '../../support/fake_platform.dart';
import '../../support/open_draft.dart';
import '../../support/panel_steps.dart';

const _saved = 'Bozza salvata';
const _queued = "In attesa d'invio";

/// The Annulla window of a send ends, on the app's clock and on the Snackbar's.
Future<void> _windowEnds(WidgetTester tester) async {
  h.clock.advance(PostinoMotion.undoWindow);
  await settle(tester);
  await tester.pump(PostinoMotion.undoWindow);
  await settle(tester);
}

Future<void> _attach(WidgetTester tester, String name) async {
  h.picker.next = [
    pickedFile(name, [1, 2, 3]),
  ];
  await tapOn(tester, find.byTooltip('Allega file'));
}

/// A file whose copy waits for [gate].
PickedFile _slow(String name, Completer<void> gate) => (
  name: name,
  size: 3,
  read: () async {
    await gate.future;
    return Uint8List(3);
  },
);

void main() {
  group('the message stays', () {
    onMac('whatever page comes: another Account, a Conversazione, the Ricerca, a Sezione, the Impostazioni', (
      tester,
    ) async {
      await start(tester);
      final id = await write(tester, 'Saluti');
      quill(tester).document.insert(0, 'Ciao Ada');
      await settle(tester);
      final state = tester.state(editor);
      void same(String page) {
        expect(openInPanel().messageId, id, reason: page);
        expect(tester.state(editor), equals(state), reason: page);
        expect(bodyText(tester), startsWith('Ciao Ada'), reason: page);
      }

      await tapOn(tester, row('m1'));
      expect(find.byType(ConversationView), findsOneWidget);
      same('Conversazione');
      unawaited(Routefly.navigate(accountPath('b1')));
      await settle(tester);
      same('Account');
      openSearch();
      await settle(tester);
      expect(find.byType(SearchScreen), findsOneWidget);
      await tester.enterText(
        find.descendant(of: find.byType(SearchScreen), matching: find.byType(EditableText)).first,
        'cena',
      );
      await settle(tester);
      await settle(tester);
      expect(row('m1'), findsOneWidget, reason: 'the search works beside it');
      same('Ricerca');
      openSection(InboxSection.starred);
      await settle(tester);
      expect(find.byType(InboxSectionScreen), findsOneWidget);
      same('Sezione');
      unawaited(Routefly.navigate(routePaths.impostazioni.path));
      await settle(tester);
      expect(find.byType(PostinoSettingsPage), findsWidgets);
      same('Impostazioni');
    });

    onMac('reduced, enlarged, in a narrow window and back: text, attachments, selection and undo', (tester) async {
      await start(tester);
      await write(tester, 'Saluti', to: 'ada@example.com');
      await _attach(tester, 'nota.txt');
      await tester.tap(editor);
      await tester.pump();
      final text = quill(tester)..replaceText(0, 0, 'Ciao Ada', const TextSelection.collapsed(offset: 8));
      await settle(tester);
      text.updateSelection(const TextSelection(baseOffset: 0, extentOffset: 4), ChangeSource.local);
      await settle(tester);
      expect(text.hasUndo, isTrue);

      void same(String size) {
        expect(quill(tester), equals(text), reason: size);
        expect(bodyText(tester), startsWith('Ciao Ada'), reason: size);
        expect(text.selection, const TextSelection(baseOffset: 0, extentOffset: 4), reason: size);
        expect(text.hasUndo, isTrue, reason: size);
        expect(fieldText(tester, 'A'), 'ada@example.com', reason: size);
        expect(fieldText(tester, 'Oggetto'), 'Saluti', reason: size);
        expect(find.text('nota.txt'), findsOneWidget, reason: size);
        expect(FocusManager.instance.primaryFocus?.debugLabel, 'Editor', reason: size);
      }

      await tapOn(tester, command('Ingrandisci'));
      expect(tester.getSize(surface), const Size(1600 - 48, 900 - 48));
      same('enlarged');
      await tapOn(tester, command('Ripristina'));
      expect(tester.getSize(surface), const Size(560, 600));
      same('back from enlarged');
      await tapOn(tester, command('Riduci'));
      expect(composer, findsNothing);
      await tapOn(tester, command('Ripristina'));
      same('back from reduced');
      await tapOn(tester, command('Riduci'));
      await tapOn(tester, command('Ingrandisci'));
      same('enlarged from reduced');
      await tapOn(tester, command('Ripristina'));
      tester.view.physicalSize = const Size(700, 900);
      await settle(tester);
      expect(tester.getSize(surface), const Size(700, 900));
      expect(command('Ingrandisci'), findsNothing, reason: 'it has the whole window already');
      same('narrow');
      tester.view.physicalSize = wide;
      await settle(tester);
      expect(tester.getSize(surface), const Size(560, 600));
      same('wide again');
      text.undo();
      await settle(tester);
      expect(bodyText(tester), isNot(contains('Ciao')));
    });

    onMac('a file still being copied as the panel is reduced is attached', (tester) async {
      await start(tester);
      await write(tester, 'Saluti');
      final gate = Completer<void>();
      h.picker.next = [_slow('lento.bin', gate)];
      await tapOn(tester, find.byTooltip('Allega file'));
      await tapOn(tester, command('Riduci'));
      gate.complete();
      await settle(tester);
      await tapOn(tester, command('Ripristina'));
      expect(find.text('lento.bin'), findsOneWidget);
    });

    onMac('the bar of the reduced panel has the Oggetto, «Nuovo messaggio» without one', (tester) async {
      await start(tester);
      await tapOn(tester, find.text('Scrivi'));
      await tapOn(tester, command('Riduci'));
      expect(find.descendant(of: bar, matching: find.text('Nuovo messaggio')), findsOneWidget);
      await tapOn(tester, command('Ripristina'));
      await tester.enterText(field('Oggetto'), 'Saluti');
      await settle(tester);
      await tapOn(tester, command('Riduci'));
      expect(find.descendant(of: bar, matching: find.text('Saluti')), findsOneWidget);
    });
  });

  group('closing', () {
    for (final (how, close) in <(String, Future<void> Function(WidgetTester))>[
      ('Chiudi', (t) => tapOn(t, command('Chiudi'))),
      ('Esc', (t) => press(t, LogicalKeyboardKey.escape)),
    ]) {
      onMac('$how saves the Bozza, with no notice', (tester) async {
        await start(tester);
        await write(tester, 'Saluti');
        await close(tester);
        expect(panel.draft, isNull);
        expect(composer, findsNothing);
        expect(find.byType(PostinoSnackbar), findsNothing);
        expect(await draftSubjects(tester), ['Saluti']);
      });

      onMac('$how of an empty message saves nothing, with no notice', (tester) async {
        await start(tester);
        await tapOn(tester, find.text('Scrivi'));
        await close(tester);
        expect(panel.draft, isNull);
        expect(find.byType(PostinoSnackbar), findsNothing);
        expect(await draftSubjects(tester), isEmpty);
      });
    }

    onMac('Chiudi from the bar saves the Bozza', (tester) async {
      await start(tester);
      await write(tester, 'Saluti');
      await tapOn(tester, command('Riduci'));
      await tapOn(tester, command('Chiudi'));
      expect(panel.draft, isNull);
      expect(bar, findsNothing);
      expect(await draftSubjects(tester), ['Saluti']);
    });
  });

  group('another message', () {
    onMac('takes the place of the first, saved as it is; Riapri brings it back', (tester) async {
      await start(tester);
      final first = await write(tester, 'Saluti', to: 'ada@example.com');
      await _attach(tester, 'nota.txt');
      await reply(tester);
      expect(openInPanel().from, 't');
      expect(notice(_saved), findsOneWidget);

      await tapOn(tester, snackbarAction('Riapri'));
      expect(openInPanel().messageId, first);
      expect(fieldText(tester, 'A'), 'ada@example.com');
      expect(fieldText(tester, 'Oggetto'), 'Saluti');
      expect(find.text('nota.txt'), findsOneWidget);
    });

    onMac('waits for the last save of the first: only then the notice, with the very last version', (tester) async {
      await start(tester);
      final sync = await holdSync();
      await write(tester, 'Saluti');
      sync.save = Completer<void>();
      await tester.enterText(field('Oggetto'), 'Saluti e baci');
      await settle(tester);
      await tapOn(tester, find.text('Scrivi'));
      expect(fieldText(tester, 'Oggetto'), 'Saluti e baci', reason: 'still there');
      expect(notice(_saved), findsNothing);

      sync.save!.complete();
      await settle(tester);
      expect(fieldText(tester, 'Oggetto'), '');
      expect(notice(_saved), findsOneWidget);
      expect(await draftSubjects(tester), ['Saluti e baci']);
    });

    onMac('does not open when the first cannot be saved: it stays and says so', (tester) async {
      await start(tester);
      final sync = await holdSync();
      final first = await write(tester, 'Saluti');
      sync.refused = true;
      await tester.enterText(field('Oggetto'), 'Saluti e baci');
      await settle(tester);
      expect(tester.takeException(), isStateError);
      await tapOn(tester, command('Riduci'));
      await tapOn(tester, find.text('Scrivi'));
      expect(openInPanel().messageId, first);
      expect(fieldText(tester, 'Oggetto'), 'Saluti e baci');
      expect(notice(_saved), findsNothing);
      expect(find.text('Bozza non salvata: non chiudere, o il testo si perde'), findsOneWidget);

      sync.refused = false;
      await tapOn(tester, find.text('Scrivi'));
      expect(notice(_saved), findsOneWidget);
      expect(await draftSubjects(tester), ['Saluti e baci']);
    });

    onMac('opens after a file whose save failed, once the Bozza can be saved; the file is in it', (tester) async {
      await start(tester);
      final sync = await holdSync();
      final first = await write(tester, 'Saluti');
      sync.refused = true;
      await _attach(tester, 'nota.txt');
      expect(tester.takeException(), isStateError);
      await tapOn(tester, find.text('Scrivi'));
      expect(openInPanel().messageId, first, reason: 'still not saved');
      expect(find.text('Bozza non salvata: non chiudere, o il testo si perde'), findsOneWidget);

      sync.refused = false;
      await tapOn(tester, find.text('Scrivi'));
      expect(openInPanel().messageId, isNot(first));
      await tapOn(tester, snackbarAction('Riapri'));
      expect(openInPanel().messageId, first);
      expect(find.text('nota.txt'), findsOneWidget);
    });

    onMac('waits for a file of the first still being copied: it is in its Bozza', (tester) async {
      await start(tester);
      final first = await write(tester, 'Saluti');
      final gate = Completer<void>();
      h.picker.next = [_slow('lento.bin', gate)];
      await tapOn(tester, find.byTooltip('Allega file'));
      await tapOn(tester, find.text('Scrivi'));
      expect(openInPanel().messageId, first, reason: 'the copy is not over');
      gate.complete();
      await settle(tester);
      expect(openInPanel().messageId, isNot(first));
      await tapOn(tester, snackbarAction('Riapri'));
      expect(find.text('lento.bin'), findsOneWidget);
    });

    onMac('waits for a file added while the last save is awaited too', (tester) async {
      await start(tester);
      final sync = await holdSync();
      final first = await write(tester, 'Saluti');
      sync.save = Completer<void>();
      await tester.enterText(field('Oggetto'), 'Saluti e baci');
      await settle(tester);
      await tapOn(tester, find.text('Scrivi'));
      expect(openInPanel().messageId, first, reason: 'the save is not over');
      final gate = Completer<void>();
      h.picker.next = [_slow('tardi.bin', gate)];
      await tapOn(tester, find.byTooltip('Allega file'));
      sync.save!.complete();
      sync.save = null;
      await settle(tester);
      expect(openInPanel().messageId, first, reason: 'the copy is not over');
      gate.complete();
      await settle(tester);
      expect(openInPanel().messageId, isNot(first));
      await tapOn(tester, snackbarAction('Riapri'));
      expect(find.text('tardi.bin'), findsOneWidget);
    });

    onMac('waits for the picker still open, and for the file chosen in it', (tester) async {
      await start(tester);
      final first = await write(tester, 'Saluti');
      h.picker.open = Completer<void>();
      addTearDown(() => h.picker.open = null);
      await _attach(tester, 'scelto.bin');
      await tapOn(tester, find.text('Scrivi'));
      expect(openInPanel().messageId, first, reason: 'the picker is open');
      h.picker.open!.complete();
      await settle(tester);
      expect(openInPanel().messageId, isNot(first));
      await tapOn(tester, snackbarAction('Riapri'));
      expect(find.text('scelto.bin'), findsOneWidget);
    });

    onMac('takes the link dialog of the first away with it', (tester) async {
      await start(tester);
      final first = await write(tester, 'Saluti');
      await tapOn(tester, editor);
      await tapOn(tester, find.byTooltip('Link'));
      expect(find.byType(AlertDialog), findsOneWidget);
      // A notification of a send that failed.
      openDraft('a1', '<altra@example.com>');
      await settle(tester);
      expect(openInPanel().messageId, isNot(first));
      expect(find.byType(AlertDialog), findsNothing);
      expect(tester.takeException(), isNull);
      await tester.enterText(field('Oggetto'), 'Altra');
      expect(fieldText(tester, 'Oggetto'), 'Altra', reason: 'the panel is free');
    });

    onMac('over an empty one gives no notice and saves nothing', (tester) async {
      await start(tester);
      await tapOn(tester, find.text('Scrivi'));
      await reply(tester);
      expect(openInPanel().from, 't');
      expect(find.byType(PostinoSnackbar), findsNothing);
      expect(await draftSubjects(tester), ['Re: Cena']);
    });

    onMac('the very same Bozza just comes forward, out of its bar', (tester) async {
      await start(tester);
      final id = await write(tester, 'Saluti');
      final state = tester.state(editor);
      await tapOn(tester, command('Riduci'));
      openDraft('a1', id);
      await settle(tester);
      expect(surface, findsOneWidget);
      expect(tester.state(editor), same(state));
      expect(focusInPanel, isTrue);
      expect(find.byType(PostinoSnackbar), findsNothing);
    });

    onMac('the very same Bozza, moved to another Account with Da, just comes forward from that Account too', (
      tester,
    ) async {
      await start(tester);
      await tapOn(tester, find.text('Scrivi'));
      await tapOn(tester, find.byType(PostinoSenderPicker));
      await tapOn(tester, find.widgetWithText(MenuItemButton, 'b1@example.com'));
      await tester.enterText(field('Oggetto'), 'Da b');
      await settle(tester);
      final draft = openInPanel();
      expect((draft.accountId, draft.sender), ('a1', 'b1'));
      final state = tester.state(editor);
      await tapOn(tester, command('Riduci'));
      openDraft('b1', draft.messageId);
      await settle(tester);
      expect(openInPanel(), same(draft));
      expect(tester.state(editor), same(state));
      expect(surface, findsOneWidget);
      expect(find.byType(PostinoSnackbar), findsNothing);
    });

    onMac('over the Bozza of an Account removed meanwhile opens, and does not say it is saved', (tester) async {
      await start(tester);
      await write(tester, 'Saluti');
      unawaited(Routefly.navigate(accountPath('b1')));
      await settle(tester);
      // Not awaited: it goes on between the frames.
      unawaited(GetIt.I<AccountsRepository>().remove('a1'));
      await settle(tester);
      await settle(tester);
      expect(await tester.runAsync(() => GetIt.I<AccountsRepository>().watchAccounts().first), hasLength(1));
      openDraft('b1', '<altra@example.com>');
      await settle(tester);
      expect(openInPanel().messageId, '<altra@example.com>');
      expect(notice(_saved), findsNothing);
    });

    onMac('two at once leave one, and nothing is lost', (tester) async {
      await start(tester);
      await write(tester, 'Saluti');
      openDraft('a1', '<uno@example.com>');
      openDraft('a1', '<due@example.com>');
      await settle(tester);
      expect(openInPanel().messageId, '<due@example.com>');
      expect(notice(_saved), findsOneWidget);
      expect(await draftSubjects(tester), ['Saluti']);
    });
  });

  group('Invia', () {
    onMac('closes the panel; Annulla reopens the Bozza in the panel', (tester) async {
      await start(tester);
      final id = await write(tester, 'Saluti', to: 'ada@example.com');
      await tapOn(tester, find.byTooltip('Invia'));
      expect(panel.draft, isNull);
      expect(notice(_queued), findsOneWidget);
      await tapOn(tester, snackbarAction('Annulla'));
      expect(openInPanel().messageId, id);
      expect(fieldText(tester, 'Oggetto'), 'Saluti');
      await _windowEnds(tester);
      expect(gmail.sent, isEmpty);
    });

    onMac('going on while another message opens: that one stays, and Annulla brings the first back', (tester) async {
      await start(tester);
      final sync = await holdSync();
      final first = await write(tester, 'Saluti', to: 'ada@example.com');
      sync.send_ = Completer<void>();
      await tapOn(tester, find.byTooltip('Invia'));
      await tapOn(tester, find.text('Scrivi'));
      await tester.enterText(field('Oggetto'), 'Seconda');
      await settle(tester);
      final second = openInPanel().messageId;
      expect(second, isNot(first));
      expect(notice(_saved), findsNothing, reason: 'it is leaving, not in the Bozze');

      sync.send_!.complete();
      await settle(tester);
      expect(openInPanel().messageId, second);
      expect(notice(_queued), findsOneWidget);
      await tapOn(tester, snackbarAction('Annulla'));
      expect(openInPanel().messageId, first);
      await _windowEnds(tester);
      expect(gmail.sent, isEmpty);
      expect(await draftSubjects(tester), unorderedEquals(['Saluti', 'Seconda']));
    });

    onMac('going on after Chiudi: the message is queued, and sent', (tester) async {
      await start(tester);
      final sync = await holdSync();
      await write(tester, 'Saluti', to: 'ada@example.com');
      sync.send_ = Completer<void>();
      await tapOn(tester, find.byTooltip('Invia'));
      await tapOn(tester, command('Chiudi'));
      expect(panel.draft, isNull);
      sync.send_!.complete();
      await settle(tester);
      expect(notice(_queued), findsOneWidget);
      await _windowEnds(tester);
      expect(gmail.sent, hasLength(1));
    });

    onMac('failing with the panel reduced brings it back with the reason, the focus where it was', (tester) async {
      await start(tester);
      final sync = await holdSync();
      await write(tester, 'Saluti', to: 'ada@example.com');
      sync
        ..send_ = Completer<void>()
        ..failure = const OfflineFailure();
      await tapOn(tester, find.byTooltip('Invia'));
      await tapOn(tester, command('Riduci'));
      await tapOn(tester, row('m1'));
      expect(composer, findsNothing);
      sync.send_!.complete();
      await settle(tester);
      expect(composer, findsOneWidget);
      expect(find.byKey(const ValueKey('send-error')).hitTestable(), findsOneWidget);
      expect(focusInPanel, isFalse, reason: 'it does not take the keyboard from who is reading');
    });

    onMac('failing once the panel has another message says so, and Riapri opens the first', (tester) async {
      await start(tester);
      final sync = await holdSync();
      final first = await write(tester, 'Saluti', to: 'ada@example.com');
      sync
        ..send_ = Completer<void>()
        ..failure = const OfflineFailure();
      await tapOn(tester, find.byTooltip('Invia'));
      await tapOn(tester, find.text('Scrivi'));
      sync.send_!.complete();
      await settle(tester);
      expect(notice('Invio non riuscito'), findsOneWidget);
      await tapOn(tester, snackbarAction('Riapri'));
      expect(openInPanel().messageId, first);
      expect(fieldText(tester, 'Oggetto'), 'Saluti');
    });
  });
}
