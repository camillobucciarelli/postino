// Steps of the tests of the compositore's panel (#425): the app on desktop, with two Accounts and a MailSync whose
// saves and sends can be held or refused.
import 'dart:async';

import 'package:flutter/foundation.dart';
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_quill/flutter_quill.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get_it/get_it.dart';
import 'package:postino/app/posta/composer_panel.dart';
import 'package:postino/core/domain/inbox_repository.dart';
import 'package:postino/core/domain/mail_action.dart';
import 'package:postino/core/domain/mail_sync.dart';
import 'package:postino/core/domain/message.dart';
import 'package:postino/core/domain/result.dart';
import 'package:postino/core/domain/sync_status.dart';
import 'package:postino/design_system/design_system.dart';
import 'package:postino/i18n/strings.g.dart';
import 'package:postino/main.dart';
import 'package:routefly/routefly.dart';

import 'fake_mail_provider.dart';
import 'harness.dart';

const wide = Size(1600, 900);

/// The smallest window of the desktop runners.
const smallest = Size(900, 600);

late Harness h;
late FakeMailProvider gmail;

/// The app on the Posta unificata: «Cena» (t) and «Altro» (o) with an attachment each, and [extra] more messages.
Future<void> start(WidgetTester tester, {Size size = wide, int extra = 0}) async {
  tester.view
    ..physicalSize = size
    ..devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  h = await Harness.create();
  gmail = await h.addAccount('a1');
  gmail
    ..deliver(
      msg(
        'm1',
        conversationId: 't',
        from: 'bruno@example.com',
        to: ['a1@example.com'],
        subject: 'Cena',
        date: DateTime.utc(2026, 10, 2),
        isRead: true,
        isStarred: true,
      ),
    )
    ..deliver(
      msg(
        'o1',
        conversationId: 'o',
        from: 'carla@example.com',
        to: ['a1@example.com'],
        subject: 'Altro',
        date: DateTime.utc(2026, 10),
        isRead: true,
      ),
    )
    ..attach('m1', 'Contratto.pdf', [1, 2, 3]);
  for (var i = 0; i < extra; i++) {
    gmail.deliver(
      msg(
        'x$i',
        conversationId: 'x$i',
        subject: 'Riga $i',
        date: DateTime.utc(2026, 9).subtract(Duration(days: i)),
      ),
    );
  }
  await h.addAccount('b1');
  LocaleSettings.setLocaleSync(AppLocale.it);
  await tester.pumpWidget(TranslationProvider(child: const PostinoApp()));
  // Routefly keeps the last navigation in statics.
  unawaited(Routefly.navigate(routePaths.posta.path));
  await tester.pumpAndSettle();
}

/// Frames plus the event queue; bounded pumps, never pumpAndSettle: a Snackbar ticks while shown.
Future<void> settle(WidgetTester tester) async {
  for (var i = 0; i < 8; i++) {
    await tester.pump(const Duration(milliseconds: 100));
    await tester.runAsync(pumpEventQueue);
  }
}

Future<void> tapOn(WidgetTester tester, Finder f) async {
  await tester.tap(f);
  await settle(tester);
}

Future<void> press(WidgetTester tester, LogicalKeyboardKey key) async {
  await tester.sendKeyEvent(key);
  await settle(tester);
}

/// A test on macOS, with the semantics on. The app goes at the end, the composer with it: its Bozza is synced before
/// the next test resets the database.
void onMac(String name, Future<void> Function(WidgetTester) body) => onPlatform(TargetPlatform.macOS, name, body);

/// [onMac] on [platform].
void onPlatform(TargetPlatform platform, String name, Future<void> Function(WidgetTester) body) =>
    testWidgets(name, (tester) async {
      debugDefaultTargetPlatformOverride = platform;
      final semantics = tester.ensureSemantics();
      try {
        await body(tester);
        // Routefly keeps the last address in statics: one of a Bozza, left by a test on a phone, would open the panel as
        // the next one starts on desktop.
        if (find.byType(PostinoApp).evaluate().isNotEmpty) {
          unawaited(Routefly.navigate(routePaths.posta.path));
          await settle(tester);
        }
        await tester.pumpWidget(const SizedBox.shrink());
        await tester.runAsync(pumpEventQueue);
      } finally {
        semantics.dispose();
        debugDefaultTargetPlatformOverride = null;
      }
    });

ComposerPanel get panel => GetIt.I<ComposerPanel>();
Finder get composer => find.byType(PostinoComposerLayout);
Finder get bar => find.byType(PostinoPanelBar);
Finder get editor => find.byType(QuillEditor);

/// The panel on screen, not its bar.
Finder get surface => find.byKey(const ValueKey('panel'));
Finder row(String id) => find.byKey(ValueKey('row-a1-$id'));
Finder notice(String text) => find.text(text).hitTestable();
Finder snackbarAction(String label) => find.widgetWithText(PostinoButton, label).hitTestable();

/// A command of the panel, or of its bar: Chiudi and Ripristina are other things elsewhere in the app too.
Finder command(String label) => find.descendant(of: find.byType(PostinoPanelSurface), matching: find.byTooltip(label));

Finder field(String label) => find.descendant(
  of: find.byWidgetPredicate((w) => w is PostinoComposerField && w.label == label),
  matching: find.byType(TextField, skipOffstage: false),
);

String fieldText(WidgetTester tester, String label) => tester.widget<TextField>(field(label)).controller!.text;
String bodyText(WidgetTester tester) => quill(tester).document.toPlainText();
QuillController quill(WidgetTester tester) => tester.widget<QuillEditor>(editor).controller;

/// «Scrivi», then [subject] in the Oggetto; its Message-ID.
Future<String> write(WidgetTester tester, String subject, {String? to}) async {
  await tapOn(tester, find.text('Scrivi'));
  if (to != null) await tester.enterText(field('A'), to);
  await tester.enterText(field('Oggetto'), subject);
  await settle(tester);
  return panel.draft!.messageId;
}

/// Opens «Cena» and answers it.
Future<void> reply(WidgetTester tester) async {
  await tapOn(tester, row('m1'));
  await tapOn(tester, find.byKey(const ValueKey('reply')));
}

Future<List<String>> draftSubjects(WidgetTester tester) async => [
  for (final d in (await tester.runAsync(() => GetIt.I<InboxRepository>().watchDrafts('a1').first))!) d.subject,
];

T? focusIn<T extends Widget>() => FocusManager.instance.primaryFocus?.context?.findAncestorWidgetOfExactType<T>();
bool get focusInPanel => focusIn<PostinoPanelSurface>() != null;

/// Puts a [HeldSync] before the app's MailSync, for the composers opened from now on.
Future<HeldSync> holdSync() async {
  final held = HeldSync(GetIt.I<MailSync>());
  await GetIt.I.unregister<MailSync>();
  GetIt.I.registerSingleton<MailSync>(held);
  return held;
}

/// The app's MailSync, whose saves and sends wait for [save] and [send], and fail with [refused] and [failure].
class HeldSync(final MailSync real) extends Fake implements MailSync {
  Completer<void>? save;
  Completer<void>? send_;
  bool refused = false;
  Failure? failure;

  @override
  Future<bool> saveDraft(String a, OutgoingMessage d) async {
    await save?.future;
    if (refused) throw StateError('disk full');
    return real.saveDraft(a, d);
  }

  @override
  Future<Result<DateTime>> send(String a, OutgoingMessage m) async {
    await send_?.future;
    if (failure case final f?) return Err(f);
    return real.send(a, m);
  }

  @override
  Future<void> act(String a, Iterable<String> ids, MailAction action, {Duration? hold, bool replay = true}) =>
      real.act(a, ids, action, hold: hold, replay: replay);
  @override
  Future<bool> cancelAction(String a, Iterable<String> ids, MailAction action) => real.cancelAction(a, ids, action);
  @override
  Future<Result<void>> completeConversation(String a, String c) => real.completeConversation(a, c);
  @override
  Future<void> syncAll() => real.syncAll();
  @override
  Future<bool> refresh() => real.refresh();
  @override
  Stream<Map<String, SyncStatus>> watchSyncStatus() => real.watchSyncStatus();
  @override
  Future<Result<void>> openConversation(String a, String c, {String? view}) => real.openConversation(a, c, view: view);
  @override
  Future<Result<void>> fetchBody(String a, String m) => real.fetchBody(a, m);
  @override
  Future<void> flushDrafts(String a) => real.flushDrafts(a);
  @override
  Future<String?> cancelSend(String a, String m, {bool onlyFailed = false}) =>
      real.cancelSend(a, m, onlyFailed: onlyFailed);
  @override
  Future<void> flushOutbox(String a) => real.flushOutbox(a);
  @override
  Future<Result<OutgoingMessage>> openDraft(String a, String m) => real.openDraft(a, m);
}
