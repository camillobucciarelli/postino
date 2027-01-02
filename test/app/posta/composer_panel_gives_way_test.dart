// When the panel of the compositore hides the pages, or must leave them free (#425): what arrives under it is not read,
// what opens from outside shows, and the Sessione di smistamento keeps its commands.
import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get_it/get_it.dart';
import 'package:postino/app/posta/posta_routes.dart';
import 'package:postino/core/domain/app_window.dart';
import 'package:postino/core/domain/mail_sync.dart';
import 'package:postino/core/domain/notification_target.dart';
import 'package:postino/design_system/design_system.dart';
import 'package:postino/features/posta/presentation/conversation_view.dart';
import 'package:postino/features/posta/presentation/triage_screen.dart';

import '../../support/fake_mail_provider.dart';
import '../../support/panel_steps.dart';

const _narrow = Size(800, 800);
const _saved = 'Bozza salvata';

class _Window() extends Fake implements AppWindow {
  @override
  Future<void> show() async {}
}

/// A second message of «Cena» arrives.
Future<void> _arrives(WidgetTester tester) async {
  gmail.deliver(
    msg(
      'm2',
      conversationId: 't',
      from: 'bruno@example.com',
      to: ['a1@example.com'],
      subject: 'Cena',
      date: h.clock.now(),
    ),
  );
  unawaited(GetIt.I<MailSync>().syncAll());
  await settle(tester);
  await settle(tester);
}

Future<void> _tapNotification(WidgetTester tester, NotificationTarget target) async {
  GetIt.I.registerSingleton<AppWindow>(_Window());
  h.notifications.tap(target);
  await settle(tester);
  await settle(tester);
}

/// The Sessione di smistamento on one card.
Future<void> _session(WidgetTester tester) async {
  openTriage();
  await settle(tester);
  await settle(tester);
}

void _toSort() => gmail.deliver(
  msg('n1', conversationId: 'n', from: 'dino@example.com', to: ['a1@example.com'], subject: 'Da smistare'),
);

/// Every command of the Sessione, reached with a click.
void _commandsInUse() {
  final keys = [
    for (final e in find.byWidgetPredicate((w) => w.key is ValueKey<String>).evaluate())
      if ((e.widget.key! as ValueKey<String>).value case final key
          when const {'triage-skip', 'triage-reply', 'triage-exit', 'triage-undo'}.contains(key) ||
              key.startsWith('triage-') && e.findAncestorWidgetOfExactType<PostinoTriageActionBar>() != null)
        key,
  ];
  expect(keys, containsAll(['triage-skip', 'triage-reply', 'triage-exit']));
  for (final key in keys) {
    expect(find.byKey(ValueKey(key)).hitTestable(), findsOneWidget, reason: key);
  }
}

void main() {
  group('a message that arrives in the Conversazione behind', () {
    onMac('the panel beside it is read', (tester) async {
      await start(tester);
      await reply(tester);
      await _arrives(tester);
      expect(gmail.message('m2').isRead, isTrue);
      expect(h.notifications.visibleMessages, isEmpty);
    });

    for (final (how, size, hide, show) in [
      ('the enlarged panel', wide, 'Ingrandisci', 'Ripristina'),
      ('the panel of a narrow window', _narrow, null, 'Riduci'),
    ]) {
      onMac('$how stays unread and is notified, until it is back on screen', (tester) async {
        await start(tester, size: size);
        await reply(tester);
        if (hide != null) await tapOn(tester, command(hide));
        await _arrives(tester);
        expect(gmail.message('m2').isRead, isFalse);
        expect(h.notifications.visibleMessages, {'m2'});

        await tapOn(tester, command(show));
        await settle(tester);
        expect(gmail.message('m2').isRead, isTrue);
        expect(h.notifications.visibleMessages, isEmpty);
      });
    }
  });

  group('the tap on a notification', () {
    for (final (what, target, shown) in <(String, NotificationTarget, Finder Function())>[
      (
        'of a Conversazione',
        const ConversationTarget((accountId: 'a1', conversationId: 't')),
        () => find.byType(ConversationView),
      ),
      ('of the new messages of an Account', const AccountTarget('a1'), () => row('m1')),
      // No message named: nothing to take up again.
      ('of a failed send no longer there', const SentTarget('a1'), () => find.byType(PostinoEmptyState)),
    ]) {
      for (final (where, size) in [('enlarged', wide), ('in a narrow window', _narrow)]) {
        onMac('$what reduces the panel $where, without taking the focus', (tester) async {
          await start(tester, size: size);
          final id = await write(tester, 'Saluti');
          if (size == wide) await tapOn(tester, command('Ingrandisci'));
          await _tapNotification(tester, target);
          expect(shown().hitTestable(at: const Alignment(-0.9, -0.9)), findsWidgets);
          expect(panel.size, PostinoPanelSize.reduced);
          expect(panel.draft?.messageId, id);
          expect(focusInPanel, isFalse);
          // The keys are the page's.
          await press(tester, LogicalKeyboardKey.escape);
          expect(panel.draft?.messageId, id);
          await tapOn(tester, command('Ripristina'));
          expect(fieldText(tester, 'Oggetto'), 'Saluti');
          expect(focusIn<PostinoComposerField>()?.label, 'Oggetto');
        });
      }

      onMac('$what leaves the panel beside the page as it is', (tester) async {
        await start(tester);
        await write(tester, 'Saluti');
        await _tapNotification(tester, target);
        expect(shown().hitTestable(at: const Alignment(-0.9, -0.9)), findsWidgets);
        expect(panel.size, PostinoPanelSize.normal);
        expect(surface.hitTestable(), findsOneWidget);
      });
    }
  });

  group('the Sessione di smistamento', () {
    for (final size in [smallest, const Size(1200, 800), wide]) {
      onMac('reduces the panel at ${size.width.toInt()} px: the focus is on the card, the commands are in use', (
        tester,
      ) async {
        await start(tester, size: size);
        _toSort();
        final id = await write(tester, 'Saluti');
        await _session(tester);
        expect(panel.size, PostinoPanelSize.reduced);
        expect(panel.draft?.messageId, id);
        expect(bar.hitTestable(), findsOneWidget);
        expect(focusIn<TriageScreen>(), isNotNull);
        _commandsInUse();
      });
    }

    onMac('its composer takes the place of the Bozza of the panel, which is saved: no Riapri over it', (tester) async {
      await start(tester);
      _toSort();
      await write(tester, 'Saluti');
      await _session(tester);
      await tapOn(tester, find.byKey(const ValueKey('triage-reply')));
      expect(panel.draft, isNull);
      expect(composer, findsOneWidget);
      expect(notice(_saved), findsOneWidget);
      expect(find.text('Riapri'), findsNothing);
      expect(await draftSubjects(tester), contains('Saluti'));
    });

    onMac('Annulla of its send makes room too: one composer, in the Sessione', (tester) async {
      await start(tester);
      _toSort();
      await _session(tester);
      await tapOn(tester, find.byKey(const ValueKey('triage-reply')));
      await tapOn(tester, find.byTooltip('Invia'));
      expect(composer, findsNothing);
      // Meanwhile another Bozza opens in the panel, as from the notice of a send that failed.
      openDraft('a1', '<altra@example.com>');
      await settle(tester);
      await tester.enterText(field('Oggetto'), 'Saluti');
      await settle(tester);
      await tapOn(tester, snackbarAction('Annulla'));
      await settle(tester);
      expect(panel.draft, isNull);
      expect(composer, findsOneWidget);
      expect(fieldText(tester, 'Oggetto'), 'Re: Da smistare');
      expect(await draftSubjects(tester), contains('Saluti'));
    });

    onMac('a Bozza that opens in the panel closes the composer of the Sessione, whose Bozza is saved', (tester) async {
      await start(tester);
      _toSort();
      await _session(tester);
      await tapOn(tester, find.byKey(const ValueKey('triage-reply')));
      openDraft('a1', '<altra@example.com>');
      await settle(tester);
      expect(panel.draft?.messageId, '<altra@example.com>');
      expect(composer, findsOneWidget);
      expect(fieldText(tester, 'Oggetto'), '');
      expect(find.byType(TriageScreen), findsOneWidget);
      expect(await draftSubjects(tester), ['Re: Da smistare']);
    });
  });
}
