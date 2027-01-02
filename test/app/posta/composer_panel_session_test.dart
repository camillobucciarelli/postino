// The composer of the Sessione di smistamento, over its page, and the panel (#425): one at a time, and the one that
// leaves its place is saved first, or stays and says why.
import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:postino/app/posta/open_composer.dart';
import 'package:postino/app/posta/posta_routes.dart';
import 'package:postino/core/domain/result.dart';
import 'package:postino/design_system/design_system.dart';
import 'package:postino/features/composizione/presentation/composer_view.dart';
import 'package:postino/features/posta/presentation/triage_screen.dart';
import 'package:postino/main.dart' show routePaths;
import 'package:routefly/routefly.dart';

import '../../support/fake_mail_provider.dart';
import '../../support/panel_steps.dart';

const _saved = 'Bozza salvata';
const _unsaved = 'Bozza non salvata: non chiudere, o il testo si perde';
const _other = '<altra@example.com>';

/// Every composer there is, those under another page too.
int get _composers => find.byType(PostinoComposerLayout, skipOffstage: false).evaluate().length;
String get _open => (find.byType(ComposerView).evaluate().single.widget as ComposerView).messageId;
String get _card => (find.byType(PostinoTriageCard).evaluate().last.widget as PostinoTriageCard).subject;

/// The Sessione on three cards, the saves held by [HeldSync].
Future<HeldSync> _session(WidgetTester tester) async {
  await start(tester);
  final sync = await holdSync();
  for (var i = 0; i < 3; i++) {
    gmail.deliver(
      msg(
        'n$i',
        conversationId: 'n$i',
        from: 'dino$i@example.com',
        to: ['a1@example.com'],
        subject: 'Smista $i',
        date: DateTime.utc(2026, 10, 1, 9, i),
      ),
    );
  }
  openTriage();
  await settle(tester);
  await settle(tester);
  return sync;
}

Future<void> _reply(WidgetTester tester) async {
  await press(tester, LogicalKeyboardKey.keyR);
  expect(_composers, 1);
  expect(panel.draft, isNull);
}

Future<void> _openInPanel(WidgetTester tester, String id) async {
  openDraft('a1', id);
  await settle(tester);
  expect(_composers, 1);
}

BuildContext _page(WidgetTester tester) => tester.element(find.byType(TriageScreen, skipOffstage: false));

/// Leaves the Sessione for the Posta, whatever is over it.
Future<void> _leave(WidgetTester tester) async {
  unawaited(Routefly.navigate(routePaths.posta.path));
  await settle(tester);
  await settle(tester);
  expect(find.byType(TriageScreen, skipOffstage: false), findsNothing);
}

void main() {
  onMac('it is a page, not the panel: no field takes the focus, Indietro in a narrow window, no command of the panel', (
    tester,
  ) async {
    await _session(tester);
    tester.view.physicalSize = const Size(800, 800);
    await settle(tester);
    await _reply(tester);
    expect(focusIn<PostinoComposerLayout>(), isNull);
    expect(find.byTooltip('Riduci'), findsNothing);
    // In the editor Esc is the editor's; only in the panel it closes the composer.
    await tapOn(tester, editor);
    await press(tester, LogicalKeyboardKey.escape);
    expect(_composers, 1);
    await tapOn(tester, find.byTooltip('Indietro').hitTestable());
    expect(_composers, 0);
    expect(_card, 'Smista 0');
  });

  onMac('that cannot be saved stays and says so, and the other Bozza does not open', (tester) async {
    final sync = await _session(tester);
    await _reply(tester);
    final id = _open;
    sync.refused = true;
    await tester.enterText(field('Oggetto'), 'Testo prezioso');
    await settle(tester);
    expect(tester.takeException(), isStateError);
    await _openInPanel(tester, _other);
    expect(panel.draft, isNull);
    expect(_open, id);
    expect(fieldText(tester, 'Oggetto'), 'Testo prezioso');
    expect(find.text(_unsaved).hitTestable(), findsOneWidget);
    expect(notice(_saved), findsNothing);

    // Once it can be saved it leaves its place, with its text.
    sync.refused = false;
    await _openInPanel(tester, _other);
    expect(panel.draft?.messageId, _other);
    expect(notice(_saved), findsOneWidget);
    expect(find.text('Riapri'), findsNothing);
    expect(await draftSubjects(tester), ['Testo prezioso']);
    expect(_card, 'Smista 0', reason: 'it was not sent');
  });

  onMac('waits for a file still being copied, which is in its Bozza', (tester) async {
    await _session(tester);
    await _reply(tester);
    final id = _open;
    final gate = Completer<void>();
    h.picker.next = [
      (
        name: 'lento.bin',
        size: 3,
        read: () async {
          await gate.future;
          return Uint8List(3);
        },
      ),
    ];
    await tapOn(tester, find.byTooltip('Allega file'));
    await _openInPanel(tester, _other);
    expect(_open, id, reason: 'the copy is not over');
    gate.complete();
    await settle(tester);
    expect(panel.draft?.messageId, _other);
    await _openInPanel(tester, id);
    expect(find.text('lento.bin'), findsOneWidget);
  });

  onMac('with nothing written leaves its place with no notice', (tester) async {
    await _session(tester);
    unawaited(openComposer(_page(tester), 'a1', '<vuota@example.com>', inSession: true));
    await settle(tester);
    expect(_open, '<vuota@example.com>');
    await _openInPanel(tester, _other);
    expect(panel.draft?.messageId, _other);
    expect(find.byType(PostinoSnackbar), findsNothing);
    expect(await draftSubjects(tester), isEmpty);
  });

  onMac('the very same Bozza stays where it is', (tester) async {
    await _session(tester);
    await _reply(tester);
    final id = _open;
    final state = tester.state(editor);
    await _openInPanel(tester, id);
    unawaited(openComposer(_page(tester), 'a1', id, inSession: true));
    await settle(tester);
    expect((_composers, panel.draft), (1, null));
    expect(tester.state(editor), same(state));
  });

  onMac('Annulla of a send, with the reply to the next card open: one composer, and the cards stay', (tester) async {
    await _session(tester);
    await _reply(tester);
    final first = _open;
    await tapOn(tester, find.byTooltip('Invia'));
    expect(_card, 'Smista 1');
    await _reply(tester);
    await tester.enterText(field('Oggetto'), 'Seconda');
    await settle(tester);

    await tapOn(tester, snackbarAction('Annulla'));
    await settle(tester);
    expect(_composers, 1);
    expect(_open, first);
    expect(await draftSubjects(tester), unorderedEquals(['Re: Smista 0', 'Seconda']));

    // Sent again or closed, the card in front is still the one of the second reply.
    await press(tester, LogicalKeyboardKey.escape);
    expect(_composers, 0);
    expect(_card, 'Smista 1');
    expect(gmail.message('n1').isRead, isFalse);
    await _openInPanel(tester, _other);
    expect(panel.draft?.messageId, _other);
  });

  onMac('a Bozza in the panel after that Annulla finds one composer to replace', (tester) async {
    await _session(tester);
    await _reply(tester);
    await tapOn(tester, find.byTooltip('Invia'));
    await _reply(tester);
    await tapOn(tester, snackbarAction('Annulla'));
    await settle(tester);
    await _openInPanel(tester, _other);
    expect(panel.draft?.messageId, _other);
    expect(_card, 'Smista 1');
  });

  onMac('two at once leave one', (tester) async {
    await _session(tester);
    for (final id in ['<uno@example.com>', '<due@example.com>']) {
      unawaited(openComposer(_page(tester), 'a1', id, inSession: true));
    }
    await settle(tester);
    expect((_composers, _open), (1, '<due@example.com>'));
  });

  onMac('closed for another while it is being sent: a failure is said, and Riapri brings it back', (tester) async {
    final sync = await _session(tester);
    await _reply(tester);
    final id = _open;
    sync
      ..send_ = Completer<void>()
      ..failure = const OfflineFailure();
    await tapOn(tester, find.byTooltip('Invia'));
    await _openInPanel(tester, _other);
    expect(panel.draft?.messageId, _other);
    expect(notice(_saved), findsNothing);
    sync.send_!.complete();
    await settle(tester);
    expect(notice('Invio non riuscito'), findsOneWidget);
    await tapOn(tester, snackbarAction('Riapri'));
    expect((_composers, panel.draft?.messageId), (1, id));
  });

  for (final (how, gone) in [
    ('closed', (WidgetTester tester) => press(tester, LogicalKeyboardKey.escape)),
    ('gone with the Sessione', _leave),
  ]) {
    onMac('$how, its Bozza opens again in the panel', (tester) async {
      await _session(tester);
      await _reply(tester);
      final id = _open;
      await gone(tester);
      expect(_composers, 0);
      await _openInPanel(tester, id);
      expect(panel.draft?.messageId, id);
    });
  }

  onMac('asked for just before leaving the Sessione, it opens in the panel', (tester) async {
    final sync = await _session(tester);
    await _openInPanel(tester, _other);
    sync.save = Completer<void>();
    await tester.enterText(field('Oggetto'), 'Lenta');
    await settle(tester);
    unawaited(openComposer(_page(tester), 'a1', '<tardi@example.com>', inSession: true));
    await settle(tester);
    expect(panel.draft?.messageId, _other, reason: 'its save is not over');
    await _leave(tester);
    sync.save!.complete();
    sync.save = null;
    await settle(tester);
    expect((_composers, panel.draft?.messageId), (1, '<tardi@example.com>'));
  });

  onMac('closed by hand while another waits for its save: the other opens, with no notice', (tester) async {
    final sync = await _session(tester);
    await _reply(tester);
    sync.save = Completer<void>();
    await tester.enterText(field('Oggetto'), 'Lenta');
    await settle(tester);
    await _openInPanel(tester, _other);
    expect(panel.draft, isNull, reason: 'the save is not over');
    await tapOn(tester, find.byTooltip('Chiudi').hitTestable());
    expect(_composers, 0);
    sync.save!.complete();
    sync.save = null;
    await settle(tester);
    expect((_composers, panel.draft?.messageId), (1, _other));
    expect(notice(_saved), findsNothing);
  });

  onMac('Annulla of a send, with a second reply that cannot be saved: the second stays and says so', (tester) async {
    final sync = await _session(tester);
    await _reply(tester);
    await tapOn(tester, find.byTooltip('Invia'));
    await _reply(tester);
    final second = _open;
    sync.refused = true;
    await tester.enterText(field('Oggetto'), 'Seconda');
    await settle(tester);
    expect(tester.takeException(), isStateError);
    await tapOn(tester, snackbarAction('Annulla'));
    await settle(tester);
    expect((_composers, _open), (1, second));
    expect(find.text(_unsaved).hitTestable(), findsOneWidget);

    // Saved at last: nothing is left behind.
    sync.refused = false;
    await tester.enterText(field('Oggetto'), 'Salvata');
    await settle(tester);
    expect(await draftSubjects(tester), contains('Salvata'));
  });

  onMac('does not open over a Bozza of the panel that cannot be saved, which comes out of its bar', (tester) async {
    final sync = await _session(tester);
    await _openInPanel(tester, _other);
    sync.refused = true;
    await tester.enterText(field('Oggetto'), 'Testo prezioso');
    await settle(tester);
    expect(tester.takeException(), isStateError);
    panel.reduce();
    await settle(tester);
    unawaited(openComposer(_page(tester), 'a1', '<r@example.com>', inSession: true));
    await settle(tester);
    expect((_composers, panel.draft?.messageId, panel.size), (1, _other, PostinoPanelSize.normal));
    expect(find.text(_unsaved).hitTestable(), findsOneWidget);

    // Saved at last: nothing is left behind.
    sync.refused = false;
    await tester.enterText(field('Oggetto'), 'Salvata');
    await settle(tester);
    expect(await draftSubjects(tester), contains('Salvata'));
  });
}
