// «Esporta Impostazioni…» and «Importa Impostazioni…» (#143): the entries, their outcomes, mouse, keyboard and
// screen reader.
import 'dart:async';
import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:postino/core/data/postino_database.dart';
import 'package:postino/core/domain/platform_services.dart';
import 'package:postino/i18n/strings.g.dart';
import 'package:postino/main.dart';
import 'package:routefly/routefly.dart';

import '../../support/fake_platform.dart';
import '../../support/harness.dart';

final _export = find.byKey(const ValueKey('settings-export'));
final _import = find.byKey(const ValueKey('settings-import'));
final _outcome = find.byKey(const ValueKey('settings-file-outcome'));

Finder _says(String text) => find.descendant(of: _outcome, matching: find.text(text));

Future<Harness> _start(WidgetTester tester) async {
  tester.view
    ..physicalSize = const Size(1200, 1600)
    ..devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final h = await Harness.create();
  await h.addAccount('a1');
  LocaleSettings.setLocaleSync(AppLocale.it);
  await tester.pumpWidget(TranslationProvider(child: const PostinoApp()));
  unawaited(Routefly.navigate(routePaths.impostazioni.path));
  await tester.pumpAndSettle();
  return h;
}

Future<void> _tap(WidgetTester tester, Finder what) async {
  await tester.ensureVisible(what);
  await tester.tap(what);
  await tester.pumpAndSettle();
}

PickedFile _file(Map<String, Object?> entries) =>
    pickedFile('postino-settings.json', utf8.encode(jsonEncode({'schemaVersion': 3, 'entries': entries})));

Map<String, Object?> _voce(Object value) => {'value': value, 'updatedAt': 1, 'deviceId': 'x', 'deleted': false};

void main() {
  testWidgets('the export saves the file and says so', (tester) async {
    final h = await _start(tester);
    await _tap(tester, _export);
    expect(h.saver.texts.single.$2, 'postino-settings.json');
    expect(_says('Impostazioni esportate'), findsOneWidget);
  });

  testWidgets('while the dialog is open a second tap does nothing; backing out says nothing', (tester) async {
    final h = await _start(tester);
    final dialog = h.saver.dialog = Completer<bool>();
    await _tap(tester, _export);
    await _tap(tester, _import);
    expect(h.picker.picks, 0);
    dialog.complete(false);
    await tester.pumpAndSettle();
    expect(h.saver.texts, isEmpty);
    expect(_outcome, findsNothing);
  });

  testWidgets('an export that fails says so', (tester) async {
    final h = await _start(tester);
    h.saver.failure = Exception('disk full');
    await _tap(tester, _export);
    expect(_says('Esportazione non riuscita. Riprova.'), findsOneWidget);
  });

  testWidgets('the import says how many voci came, then that none is left', (tester) async {
    final h = await _start(tester);
    h.picker.next = [
      _file({'swipe/left': _voce('archive'), 'swipe/right': _voce('delete')}),
    ];
    await _tap(tester, _import);
    expect(_says('Importate 2 voci'), findsOneWidget);
    expect(await getIt<PostinoDatabase>().postinoSettingsDao.read('swipe/left'), '"archive"');

    await _tap(tester, _import);
    expect(_says('Nessuna voce da importare: le Impostazioni qui sono già aggiornate'), findsOneWidget);

    h.picker.next = [
      _file({'swipe/left': _voce('delete')..['updatedAt'] = 2}),
    ];
    await _tap(tester, _import);
    expect(_says('Importata 1 voce'), findsOneWidget);
  });

  testWidgets('an unreadable file is refused with an error that can be understood', (tester) async {
    final h = await _start(tester);
    h.picker.next = [
      pickedFile('foto.png', const [0xff, 0x00]),
    ];
    await _tap(tester, _import);
    expect(_says('Importazione non riuscita'), findsOneWidget);
    expect(find.textContaining('Le Impostazioni di questo dispositivo non sono cambiate'), findsOneWidget);
  });

  testWidgets('each entry is a button for the screen reader, reached with Tab and opened with Enter', (tester) async {
    final h = await _start(tester);
    for (final (entry, label) in [
      (_export, 'Esporta Impostazioni…\nSalva le Impostazioni di Postino in un file'),
      (_import, 'Importa Impostazioni…\nUnisce un file esportato alle Impostazioni di questo dispositivo'),
    ]) {
      await tester.ensureVisible(entry);
      await tester.pumpAndSettle();
      expect(
        tester.getSemantics(entry),
        matchesSemantics(label: label, isButton: true, isFocusable: true, hasTapAction: true, hasFocusAction: true),
      );
    }
    bool focused() => find
        .ancestor(
          of: find.byElementPredicate((e) => e == FocusManager.instance.primaryFocus?.context),
          matching: _import,
        )
        .evaluate()
        .isNotEmpty;
    for (var i = 0; i < 60 && !focused(); i++) {
      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      await tester.pump();
    }
    expect(focused(), isTrue, reason: 'a Tab stop');
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await tester.pumpAndSettle();
    expect(h.picker.picks, 1);
  });
}
