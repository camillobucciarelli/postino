// Allegare file dal dispositivo (#416): «Allega file» and Cmd+Shift+A open the picker (a fake), each file becomes a chip
// with name and size saved in the Bozza, Rimuovi takes it away with its copy on the disk, the Provider's limit is
// checked when adding (Gmail 35 MB, Microsoft 3 MB, IMAP 25 MB, iCloud 20 MB), and the file leaves in the MIME of the sent message.
import 'dart:async';
import 'dart:convert';
import 'dart:io' show FileSystemException;

import 'package:drift/drift.dart' show TableUpdateQuery;
import 'package:enough_mail/enough_mail.dart' show MimeMessage;
import 'package:file/memory.dart' show FileSystemOp;
import 'package:flutter/foundation.dart';
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_quill/flutter_quill.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get_it/get_it.dart';
import 'package:postino/app/posta/posta_routes.dart';
import 'package:postino/core/data/postino_database.dart';
import 'package:postino/core/domain/account.dart';
import 'package:postino/core/domain/message.dart';
import 'package:postino/core/domain/platform_services.dart';
import 'package:postino/design_system/design_system.dart';
import 'package:postino/i18n/strings.g.dart';
import 'package:postino/main.dart';
import 'package:routefly/routefly.dart';

import '../../support/fake_mail_provider.dart';
import '../../support/fake_platform.dart';
import '../../support/harness.dart';
import '../../support/open_draft.dart';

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

String _openId() => openInPanel().messageId;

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

/// A file whose read waits for [gate]: the copy is in progress until it completes.
PickedFile _held(String name, Completer<void> gate) => (
  name: name,
  size: 3,
  read: () async {
    await gate.future;
    return Uint8List.fromList([1, 2, 3]);
  },
);

PostinoIconButton _button(WidgetTester tester, String label) =>
    tester.widget(find.byWidgetPredicate((w) => w is PostinoIconButton && w.label == label));

Future<void> _shortcut(WidgetTester tester, LogicalKeyboardKey key, {bool shift = false}) async {
  await tester.sendKeyDownEvent(LogicalKeyboardKey.meta);
  if (shift) await tester.sendKeyDownEvent(LogicalKeyboardKey.shift);
  await tester.sendKeyEvent(key);
  if (shift) await tester.sendKeyUpEvent(LogicalKeyboardKey.shift);
  await tester.sendKeyUpEvent(LogicalKeyboardKey.meta);
  await _settle(tester);
}

/// The attachments of the local Bozza [messageId] as saved now, before any sync.
Future<List<String>> _localNames(WidgetTester tester, String messageId) async {
  final row = await tester.runAsync(() => GetIt.I<PostinoDatabase>().draftsDao.byId(_id, messageId));
  return [for (final a in row?.attachments ?? const <ForwardedAttachment>[]) a.attachment.name];
}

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

  _onMac('Tab goes from Oggetto to the editor, over the attachments; the screen reader reads them in between', (
    tester,
  ) async {
    await _start(tester);
    await _write(tester);
    await _attach(tester, [
      pickedFile('Contratto.pdf', [1, 2, 3]),
    ]);
    await tester.tap(_field('Oggetto'));
    await tester.pump();
    await tester.sendKeyEvent(LogicalKeyboardKey.tab);
    await tester.pump();
    expect(primaryFocus?.debugLabel, 'Editor');

    final spoken = [for (final n in tester.semantics.simulatedAccessibilityTraversal()) '${n.label} ${n.tooltip}'];
    final order = [
      for (final l in ['Oggetto', 'Contratto.pdf', 'Rimuovi', 'Corpo del messaggio'])
        spoken.indexWhere((s) => s.contains(l)),
    ];
    expect(order, isNot(contains(-1)), reason: '$spoken');
    expect(order, [...order]..sort());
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

  // shown: the limit in MiB as the composer prints it (iCloud's 20 000 000 bytes read «19 MB»).
  for (final (kind, mb, shown) in [
    (ProviderKind.gmail, 35, 35),
    (ProviderKind.microsoft, 3, 3),
    (ProviderKind.imap, 25, 25),
    (ProviderKind.icloud, 20, 19),
  ]) {
    _onMac('over the ${kind.name} limit the file is not added and the reason is announced', (tester) async {
      await _start(tester, kind: kind);
      await _write(tester);
      await _attach(tester, [
        pickedFile('piccolo.txt', [1]),
        _huge('enorme.zip', mb * 1024 * 1024),
      ]);
      expect(find.text('piccolo.txt'), findsOneWidget);
      expect(find.text('enorme.zip'), findsNothing);
      final reason = find.text(
        '«enorme.zip» non allegato: il messaggio supererebbe il limite di $shown MB del Provider',
      );
      expect(reason, findsOneWidget);
      expect(find.ancestor(of: reason, matching: _announced), findsOneWidget);
      expect(_copies, hasLength(1));
    });
  }

  for (final kind in [ProviderKind.imap, ProviderKind.icloud]) {
    _onMac('under the ${kind.name} limit the file is added', (tester) async {
      await _start(tester, kind: kind);
      await _write(tester);
      await _attach(tester, [(name: 'grande.bin', size: 10 * 1024 * 1024, read: () async => Uint8List(16))]);
      expect(find.text('grande.bin'), findsOneWidget);
      expect(find.textContaining('non allegato'), findsNothing);
    });
  }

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

  _onMac('while a file is being copied Invia, Allega file and their shortcuts wait; then they work again', (
    tester,
  ) async {
    await _start(tester);
    await _write(tester);
    final gate = Completer<void>();
    await _attach(tester, [_held('lento.bin', gate)]);
    expect(_button(tester, 'Invia').onPressed, isNull);
    expect(_button(tester, 'Allega file').onPressed, isNull);

    await tester.tap(_field('Oggetto'));
    await tester.pump();
    await _shortcut(tester, LogicalKeyboardKey.enter);
    await _shortcut(tester, LogicalKeyboardKey.keyA, shift: true);
    expect(h.picker.picks, 1);
    expect(provider.sendCalls, 0);
    expect(await tester.runAsync(() => GetIt.I<PostinoDatabase>().outboxDao.watch(_id).first), isEmpty);

    gate.complete();
    await _settle(tester);
    expect(find.text('lento.bin'), findsOneWidget);
    expect(_button(tester, 'Invia').onPressed, isNotNull);
    expect(_button(tester, 'Allega file').onPressed, isNotNull);
  });

  _onMac('each file copied is saved in the Bozza at once, before the next one is read', (tester) async {
    await _start(tester);
    await _write(tester);
    final id = _openId();
    final gate = Completer<void>();
    await _attach(tester, [
      pickedFile('primo.txt', [1]),
      _held('secondo.txt', gate),
    ]);
    expect(find.text('primo.txt'), findsOneWidget);
    expect(await _localNames(tester, id), ['primo.txt']);

    gate.complete();
    await _settle(tester);
    expect(await _localNames(tester, id), ['primo.txt', 'secondo.txt']);
  });

  _onMac('Rimuovi deletes the copy only once the Bozza without it is saved', (tester) async {
    await _start(tester);
    await _write(tester);
    await _attach(tester, [
      pickedFile('a.txt', [1]),
    ]);
    final db = GetIt.I<PostinoDatabase>();
    var saves = 0;
    final sub = db.tableUpdates(TableUpdateQuery.onTable(db.drafts)).listen((_) => saves++);
    addTearDown(sub.cancel);
    int? savesAtDelete;
    h.onFileOp = (path, op) {
      if (op == FileSystemOp.delete && path.contains('draft-attachments')) savesAtDelete = saves;
    };
    await _settle(tester);
    final before = saves;

    await tester.tap(find.byTooltip('Rimuovi'));
    await _settle(tester);
    expect(_copies, isEmpty);
    expect(savesAtDelete, greaterThan(before));
  });

  _onMac('a file that cannot be read is not added and the reason is announced; the others are', (tester) async {
    await _start(tester);
    await _write(tester);
    await _attach(tester, [
      (name: 'rotto.pdf', size: 4, read: () async => throw const FileSystemException('gone')),
      pickedFile('buono.txt', [1]),
    ]);
    expect(find.text('rotto.pdf'), findsNothing);
    expect(find.text('buono.txt'), findsOneWidget);
    final reason = find.text('«rotto.pdf» non allegato: file non leggibile');
    expect(reason, findsOneWidget);
    expect(find.ancestor(of: reason, matching: _announced), findsOneWidget);
  });

  _onMac('several files over the limit are announced together in one message', (tester) async {
    await _start(tester, kind: ProviderKind.microsoft);
    await _write(tester);
    await _attach(tester, [_huge('uno.zip', 3 * 1024 * 1024), _huge('due.zip', 3 * 1024 * 1024)]);
    expect(
      find.text('«uno.zip», «due.zip» non allegati: il messaggio supererebbe il limite di 3 MB del Provider'),
      findsOneWidget,
    );
  });

  _onMac('a file that grows after the check is dropped with its copy and counted among those over the limit', (
    tester,
  ) async {
    await _start(tester, kind: ProviderKind.microsoft);
    await _write(tester);
    await _attach(tester, [(name: 'cresce.bin', size: 1, read: () async => Uint8List(4 * 1024 * 1024))]);
    // Past 1 MB the copy is encrypted in a real isolate, out of the fake clock.
    for (var i = 0; i < 100 && find.textContaining('non allegato').evaluate().isEmpty; i++) {
      await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 100)));
      await _settle(tester);
    }
    expect(find.text('cresce.bin'), findsNothing);
    expect(
      find.text('«cresce.bin» non allegato: il messaggio supererebbe il limite di 3 MB del Provider'),
      findsOneWidget,
    );
    expect(_copies, isEmpty);
  });

  _onMac('a composition closed during a copy that then fails raises nothing', (tester) async {
    await _start(tester);
    await _write(tester);
    final gate = Completer<void>();
    await _attach(tester, [
      (
        name: 'lento.bin',
        size: 3,
        read: () async {
          await gate.future;
          throw const FileSystemException('gone');
        },
      ),
    ]);
    await tester.tap(find.byTooltip('Chiudi'));
    await _settle(tester);
    gate.complete();
    await _settle(tester);
    expect(tester.takeException(), isNull);
  });

  _onMac('a composition closed during a copy leaves no copy behind', (tester) async {
    await _start(tester);
    await _write(tester);
    final gate = Completer<void>();
    await _attach(tester, [_held('lento.bin', gate)]);
    await tester.tap(find.byTooltip('Chiudi'));
    await _settle(tester);
    gate.complete();
    await _settle(tester);
    expect(_copies, isEmpty);
  });

  _onMac('a Bozza deleted elsewhere while open keeps its files for the next edit; closed without one, they go', (
    tester,
  ) async {
    await _start(tester);
    await _write(tester);
    final id = _openId();
    await _attach(tester, [
      pickedFile('a.txt', [1]),
    ]);
    Future<void> dropped() async {
      await tester.runAsync(() => GetIt.I<PostinoDatabase>().draftsDao.remove(_id, id));
      await _settle(tester);
    }

    await dropped();
    expect(_copies, hasLength(1));
    await tester.enterText(_field('Oggetto'), 'Di nuovo');
    await _settle(tester);
    expect(await _localNames(tester, id), ['a.txt']);

    await dropped();
    await tester.tap(find.byTooltip('Chiudi'));
    await _settle(tester);
    expect(_copies, isEmpty);
  });

  _onMac('closed while Invia prepares a message whose Bozza went elsewhere, its files are still read', (tester) async {
    await _start(tester);
    await _write(tester);
    final id = _openId();
    Future<void> until(bool Function() done) async {
      for (var i = 0; i < 100 && !done(); i++) {
        await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 100)));
        await _settle(tester);
      }
    }

    // The first one is decrypted in an isolate: the second is read only after the composition closed.
    await _attach(tester, [pickedFile('grande.bin', Uint8List(8 << 20)), pickedFile('nota.txt', utf8.encode('ciao'))]);
    await until(() => _copies.length == 2 && _button(tester, 'Invia').onPressed != null);
    await tester.runAsync(() => GetIt.I<PostinoDatabase>().draftsDao.remove(_id, id));
    await _settle(tester);
    await tester.tap(find.byTooltip('Invia'));
    await tester.pump();
    await tester.tap(find.byTooltip('Chiudi'));
    await _settle(tester);
    await until(() => _copies.isEmpty);
    h.clock.advance(PostinoMotion.undoWindow);
    await until(() => provider.sentRaw.isNotEmpty);
    expect(provider.sentRaw.single, contains('nota.txt'));
    expect(_copies, isEmpty);
  });

  _onMac('the sender cannot change while a file is being copied', (tester) async {
    await _start(tester);
    await tester.tap(find.text('Scrivi'));
    await tester.pumpAndSettle();
    PostinoSenderPicker picker() => tester.widget(find.byType(PostinoSenderPicker));
    expect(picker().enabled, isTrue);
    final gate = Completer<void>();
    await _attach(tester, [_held('lento.bin', gate)]);
    expect(picker().enabled, isFalse);
    gate.complete();
    await _settle(tester);
  });

  _onMac('a picker that throws is announced instead of left unhandled', (tester) async {
    await _start(tester);
    await _write(tester);
    h.picker.failure = StateError('no dialog');
    await _attach(tester, const []);
    expect(find.text('Impossibile aprire la selezione dei file'), findsOneWidget);
    expect(tester.takeException(), isNull);
    expect(_button(tester, 'Allega file').onPressed, isNotNull);
  });
}
