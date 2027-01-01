// The Avatar (ADR 0009, #492): the initials from the name, the tint from the address, so two people with the same name
// differ and one address is always the same.
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:postino/design_system/design_system.dart';

Widget _app(Widget child) => MaterialApp(
  theme: PostinoTheme.light(),
  home: Scaffold(body: child),
);

/// The fill of the only Avatar drawn.
Future<Color?> _tint(WidgetTester tester, Widget child) async {
  await tester.pumpWidget(_app(child));
  final circle = find.descendant(
    of: find.byType(PostinoAvatar),
    matching: find.byWidgetPredicate(
      (w) => w is Container && (w.decoration as BoxDecoration?)?.shape == BoxShape.circle,
    ),
  );
  return (tester.widget<Container>(circle).decoration! as BoxDecoration).color;
}

Future<Color?> _avatar(WidgetTester tester, String name, String address) =>
    _tint(tester, PostinoAvatar(name: name, address: address));

PostinoMessageTile _tile({String? address}) => PostinoMessageTile(
  sender: 'Ada Neri',
  address: address,
  subject: '',
  preview: '',
  time: '',
  unread: false,
  starred: false,
  semanticLabel: '',
);

PostinoThreadMessage _message({String? address}) => PostinoThreadMessage(
  sender: 'Ada Neri',
  address: address,
  time: '',
  preview: '',
  expanded: false,
  onToggle: () {},
  body: const SizedBox(),
);

Widget _card({String? address}) => SizedBox(
  height: 400,
  child: PostinoTriageCard(
    account: (color: PostinoAccountColor.sky, initial: 'L'),
    accountName: 'Lavoro',
    time: '',
    sender: 'Ada Neri',
    address: address,
    subject: '',
    moreLabel: '',
  ),
);

void main() {
  testWidgets('two people with the same name have their own tint, and the same initials', (tester) async {
    final one = await _avatar(tester, 'Ada Neri', 'ada@example.com');
    expect(find.text('AN'), findsOneWidget);
    final other = await _avatar(tester, 'Ada Neri', 'neri@example.org');
    expect(find.text('AN'), findsOneWidget);
    expect(other, isNot(one));
  });

  testWidgets('one address has one tint, whatever the name, the case and the blanks around it', (tester) async {
    final one = await _avatar(tester, 'Ada Neri', 'ada@example.com');
    expect(await _avatar(tester, 'Zoe', ' Ada@Example.COM '), one);
  });

  for (final (name, build) in [('tile', _tile), ('message', _message), ('triage card', _card)]) {
    testWidgets('the $name takes the tint from the address, or from the sender when that is the address', (
      tester,
    ) async {
      for (final address in ['ada@example.com', 'neri@example.org', null]) {
        final shown = await _tint(tester, build(address: address));
        expect(shown, await _avatar(tester, 'Zoe', address ?? 'Ada Neri'), reason: '$address');
      }
    });
  }

  testWidgets('the LabelChip keeps the tint of its name', (tester) async {
    await tester.pumpWidget(_app(const PostinoLabelChip(name: 'Viaggi')));
    final c = tester.element(find.byType(PostinoLabelChip)).pc;
    final (bg, _) = postinoTint(c, 'Viaggi');
    expect(
      find.byWidgetPredicate((w) => w is DecoratedBox && (w.decoration as BoxDecoration).color == bg),
      findsOneWidget,
    );
  });
}
