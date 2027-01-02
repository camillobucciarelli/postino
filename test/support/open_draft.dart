import 'package:flutter_test/flutter_test.dart';
import 'package:get_it/get_it.dart';
import 'package:postino/app/posta/composer_panel.dart';
import 'package:postino/design_system/design_system.dart';
import 'package:routefly/routefly.dart';

/// The Bozza open in the panel of the compositore, on desktop (#425). It must be on screen too, over the page and not
/// in its route.
PanelDraft openInPanel() {
  final draft = GetIt.I<ComposerPanel>().draft;
  expect(draft, isNotNull, reason: 'no Bozza in the panel');
  expect(find.byType(PostinoComposerLayout), findsOneWidget);
  expect(Routefly.currentUri.pathSegments, isNot(contains('bozza')), reason: 'the page behind stays');
  return draft!;
}
