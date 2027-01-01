// PostinoSpinner (#492): it turns; with reduced motion it is a still arc with the same words.
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:postino/design_system/design_system.dart';

Widget _spinner({required bool reduced}) => MaterialApp(
  theme: PostinoTheme.light(),
  home: MediaQuery(
    data: MediaQueryData(disableAnimations: reduced),
    child: const Scaffold(body: PostinoSpinner(label: 'Preparazione')),
  ),
);

void main() {
  for (final reduced in [false, true]) {
    testWidgets('reduced motion $reduced', (tester) async {
      final handle = tester.ensureSemantics();
      await tester.pumpWidget(_spinner(reduced: reduced));
      await tester.pump(const Duration(seconds: 1));
      expect(tester.binding.hasScheduledFrame, !reduced);
      // An open arc: neither empty nor the full circle of something done.
      final value = tester.widget<CircularProgressIndicator>(find.byType(CircularProgressIndicator)).value;
      expect(value, reduced ? inExclusiveRange(0, 1) : isNull);
      expect(tester.getSemantics(find.byType(PostinoSpinner)), isSemantics(label: 'Preparazione', value: ''));
      handle.dispose();
    });
  }
}
