// Allegare file dal dispositivo (#416): «Allega file» and Cmd+Shift+A open the picker (a fake), each file becomes a chip
// with name and size saved in the Bozza, Rimuovi takes it away with its copy on the disk, the Provider's limit is
// checked when adding (Gmail and Microsoft, not IMAP), and the file leaves in the MIME of the sent message.
import 'dart:async';
import 'dart:convert';

import 'package:enough_mail/enough_mail.dart' show MimeMessage;
import 'package:flutter/foundation.dart';
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_quill/flutter_quill.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:postino/app/posta/posta_routes.dart';
import 'package:postino/core/domain/account.dart';
import 'package:postino/core/domain/platform_services.dart';
import 'package:postino/design_system/design_system.dart';
import 'package:postino/i18n/strings.g.dart';
import 'package:postino/main.dart';
import 'package:routefly/routefly.dart';

import '../../support/fake_mail_provider.dart';
import '../../support/fake_platform.dart';
import '../../support/harness.dart';

const _id = 'a1';

late Harness h;
late FakeMailProvider provider;

Future<void> _start(WidgetTester tester, {ProviderKind kind = ProviderKind.gmail}) async {
  tester.view
    ..physicalSize = const Size(1600, 900)
    ..devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  h = await Harness.create();
  provider = await h.addAccount(_id, provider: kind);
  LocaleSettings.setLocaleSync(AppLocale.it);
  await tester.pumpWidget(TranslationProvider(child: const PostinoApp()));
  unawaited(Routefly.navigate(routePaths.posta.path));
  await tester.pumpAndSettle();
}

/// flutter_quill reads the platform once: macOS, as the app in QA; semantics on, for the labels.
void _onMac(String name, Future<void> Function(WidgetTester) body) => testWidgets(name, (tester) async {
  debugDefaultTargetPlatformOverride = TargetPlatform.macOS;
  final semantics = tester.ensureSemantics();
  try {
    await body(tester);
    // A composition left open hangs the next test: closed, it syncs its Bozza now.
    if (find.byTooltip('Chiudi').evaluate().isNotEmpty) {
      await tester.tap(find.byTooltip('Chiudi'));
      await _settle(tester);
    }
  } finally {
    semantics.dispose();
    debugDefaultTargetPlatformOverride = null;
  }
});

Finder _field(String label) => find.descendant(
  of: find.byWidgetPredicate((w) => w is PostinoComposerField && w.label == label),
  matching: find.byType(TextField),
);

/// Frames plus the event queue, bounded: the Snackbar of Annulla invio ticks while shown.
Future<void> _settle(WidgetTester tester) async {
  for (var i = 0; i < 4; i++) {
    await tester.pump(const Duration(milliseconds: 100));
    await tester.runAsync(pumpEventQueue);
  }
}

Future<void> _write(WidgetTester tester) async {
  await tester.tap(find.text('Scrivi'));
  await tester.pumpAndSettle();
  await tester.enterText(_field('A'), 'ada@example.com');
  await tester.enterText(_field('Oggetto'), 'Il file');
  await _settle(tester);
}

Future<void> _attach(WidgetTester tester, List<PickedFile> files) async {
  h.picker.next = files;
  await tester.tap(find.byTooltip('Allega file'));
  await _settle(tester);
  await _settle(tester);
}

String _openId() => Uri.decodeComponent(Routefly.currentUri.pathSegments[3]);

List<String> get _copies => [for (final f in h.fs.directory('/support/draft-attachments').listSync()) f.basename];

/// The attachments of the Bozza as the Provider got it once the composition closes (and syncs it).
Future<List<String>> _savedNames(WidgetTester tester, String messageId) async {
  await tester.tap(find.byTooltip('Chiudi'));
  await _settle(tester);
  return [for (final a in provider.drafts[messageId]!.attachments) a.attachment.name];
}

/// A file that claims [size] bytes: the limit refuses it before it is read.
PickedFile _huge(String name, int size) =>
    (name: name, size: size, read: () async => throw StateError('read a file over the limit'));

Finder get _announced => find.byWidgetPredicate((w) => w is Semantics && w.properties.liveRegion == true);

void main() {
  _onMac('«Allega file» adds the files picked as chips with name and size, saved in the Bozza and reopened', (
    tester,
  ) async {
    await _start(tester);
    await _write(tester);
    final id = _openId();
    await _attach(tester, [
      pickedFile('preventivo.pdf', utf8.encode('%PDF-1.4 sintetico')),
      pickedFile('foto.jpg', List.filled(2048, 7)),
    ]);

    expect(h.picker.picks, 1);
    expect(find.bySemanticsLabel('preventivo.pdf'), findsOneWidget);
    expect(find.text('foto.jpg'), findsOneWidget);
    expect(find.text('2 KB'), findsOneWidget);
    expect(find.byTooltip('Rimuovi'), findsNWidgets(2));
    expect(_copies, hasLength(2));
    expect(await _savedNames(tester, id), ['preventivo.pdf', 'foto.jpg']);

    openDraft(_id, id);
    await _settle(tester);
    expect(find.text('preventivo.pdf'), findsOneWidget);
    expect(find.text('foto.jpg'), findsOneWidget);
  });

  _onMac('Cmd+Shift+A opens the picker from a field and from the editor', (tester) async {
    await _start(tester);
    await _write(tester);
    await tester.tap(_field('Oggetto'));
    await tester.pump();
    for (final step in ['field', 'editor']) {
      if (step == 'editor') {
        await tester.tap(find.byType(QuillEditor));
        await tester.pump();
      }
      await tester.sendKeyDownEvent(LogicalKeyboardKey.meta);
      await tester.sendKeyDownEvent(LogicalKeyboardKey.shift);
      await tester.sendKeyEvent(LogicalKeyboardKey.keyA);
      await tester.sendKeyUpEvent(LogicalKeyboardKey.shift);
      await tester.sendKeyUpEvent(LogicalKeyboardKey.meta);
      await _settle(tester);
    }
    expect(h.picker.picks, 2);
  });

  _onMac('Rimuovi takes the chip out of the Bozza and deletes its copy', (tester) async {
    await _start(tester);
    await _write(tester);
    final id = _openId();
    await _attach(tester, [
      pickedFile('a.txt', [1, 2, 3]),
      pickedFile('b.txt', [4, 5]),
    ]);
    expect(_copies, hasLength(2));

    await tester.tap(find.byTooltip('Rimuovi').first);
    await _settle(tester);
    expect(find.text('a.txt'), findsNothing);
    expect(find.text('b.txt'), findsOneWidget);
    expect(_copies, hasLength(1));
    expect(await _savedNames(tester, id), ['b.txt']);
  });

  for (final (kind, mb) in [(ProviderKind.gmail, 35), (ProviderKind.microsoft, 3)]) {
    _onMac('over the ${kind.name} limit the file is not added and the reason is announced', (tester) async {
      await _start(tester, kind: kind);
      await _write(tester);
      await _attach(tester, [
        pickedFile('piccolo.txt', [1]),
        _huge('enorme.zip', mb * 1024 * 1024),
      ]);
      expect(find.text('piccolo.txt'), findsOneWidget);
      expect(find.text('enorme.zip'), findsNothing);
      final reason = find.text('«enorme.zip» non allegato: il messaggio supererebbe il limite di $mb MB del Provider');
      expect(reason, findsOneWidget);
      expect(find.ancestor(of: reason, matching: _announced), findsOneWidget);
      expect(_copies, hasLength(1));
    });
  }

  _onMac('an IMAP Account has no local limit: the server says it at submission', (tester) async {
    await _start(tester, kind: ProviderKind.imap);
    await _write(tester);
    await _attach(tester, [(name: 'grande.bin', size: 40 * 1024 * 1024, read: () async => Uint8List(16))]);
    expect(find.text('grande.bin'), findsOneWidget);
  });

  _onMac('the file leaves in the MIME of the sent message, and its copy goes after the send', (tester) async {
    await _start(tester);
    await _write(tester);
    await _attach(tester, [pickedFile('nota.txt', utf8.encode('ciao dal disco'))]);
    await tester.tap(find.byTooltip('Invia'));
    await _settle(tester);
    expect(_copies, hasLength(1), reason: 'Annulla invio may still bring the Bozza back');

    h.clock.advance(PostinoMotion.undoWindow);
    await _settle(tester);
    expect(provider.sentRaw, hasLength(1));
    final mime = MimeMessage.parseFromText(provider.sentRaw.single);
    final part = mime.findContentInfo().single;
    expect(part.fileName, 'nota.txt');
    expect(part.mediaType?.text, 'text/plain');
    expect(utf8.decode(mime.getPart(part.fetchId)!.decodeContentBinary()!), 'ciao dal disco');
    expect(_copies, isEmpty);
  });
}
