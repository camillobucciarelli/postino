// The choice of the Spazio di sincronizzazione (#461): its rows in the onboarding and in the Impostazioni. Goldens, the
// text at 200% and what the screen reader gets.
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:postino/design_system/design_system.dart';

import '../support/golden_grid.dart';

void _noop() {}

PostinoServiceRow _row(String name, String detail, {VoidCallback? onTap = _noop, bool busy = false, bool? selected}) =>
    PostinoServiceRow(
      name: name,
      initial: name[0],
      details: [detail, if (selected ?? false) 'Ricollega o cambia account'],
      opensHint: 'Si apre nel browser',
      onTap: onTap,
      busy: busy,
      selected: selected,
    );

PostinoSyncSpacePicker _connect() => PostinoSyncSpacePicker(
  services: [
    _row('Google Drive', 'In una cartella nascosta'),
    _row('Dropbox', 'In una cartella visibile, solo di Postino'),
    const PostinoServiceRow(
      name: 'Object storage S3',
      initial: 'S',
      details: ['Per esperti: un tuo bucket, per esempio su Cloudflare R2'],
      opensHint: 'Apre un modulo',
      opensHere: true,
      onTap: _noop,
    ),
  ],
);

PostinoSyncSpacePicker _off() => PostinoSyncSpacePicker(
  services: [
    _row('Google Drive', 'In una cartella nascosta', onTap: null),
    _row('Dropbox', 'In una cartella visibile, solo di Postino'),
  ],
);

PostinoSyncSpacePicker _choose() => PostinoSyncSpacePicker(
  services: [
    _row('Google Drive', 'giulia.ferri@gmail.com', selected: true),
    _row('Dropbox', 'In una cartella visibile, solo di Postino', selected: false),
  ],
  none: const PostinoServiceRow(
    name: 'Nessuno',
    initial: null,
    details: ['Le Impostazioni restano su questo dispositivo'],
    selected: false,
    onTap: _noop,
  ),
);

void main() {
  testComponentGoldens({
    'sync_space_picker_connect': _connect,
    'sync_space_picker_off': _off,
    'sync_space_picker_choose': _choose,
  });

  Future<void> pump(WidgetTester tester, Widget child, {double scale = 1}) async {
    tester.view
      ..physicalSize = const Size(320, 1200)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        theme: PostinoTheme.light(),
        home: MediaQuery.withClampedTextScaling(
          minScaleFactor: scale,
          maxScaleFactor: scale,
          child: Scaffold(body: SingleChildScrollView(child: child)),
        ),
      ),
    );
  }

  testWidgets('text at 200% wraps, and every row is at least a touch target high', (tester) async {
    for (final scale in [1.0, 2.0]) {
      await pump(tester, _choose(), scale: scale);
      expect(tester.takeException(), isNull);
      for (final row in find.byType(PostinoServiceRow).evaluate()) {
        expect(row.size!.height, greaterThanOrEqualTo(PostinoSize.touchTargetAndroid));
      }
    }
  });

  testWidgets('a row alone is a button read in one go, one of a choice says whether it is the current one', (
    tester,
  ) async {
    final handle = tester.ensureSemantics();
    await pump(tester, _connect());
    expect(
      tester.getSemantics(find.byType(PostinoServiceRow).first),
      isSemantics(
        label: 'Google Drive\nIn una cartella nascosta',
        hint: 'Si apre nel browser',
        isButton: true,
        isEnabled: true,
        hasTapAction: true,
      ),
    );
    await pump(tester, _choose());
    expect(
      tester.getSemantics(find.byType(PostinoServiceRow).first),
      isSemantics(isButton: false, isInMutuallyExclusiveGroup: true, hasCheckedState: true, isChecked: true),
    );
    handle.dispose();
  });
}
