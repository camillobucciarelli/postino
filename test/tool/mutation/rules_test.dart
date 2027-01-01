import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  // `mutation_test` (1.8.1) leaves the second group as text: the mutant does not compile and counts as killed.
  test('no mutation has two groups one after the other', () {
    final mutations = RegExp('<mutation text="([^"]*)"').allMatches(File('tool/mutation/rules.xml').readAsStringSync());
    expect(mutations, isNotEmpty);
    expect([for (final m in mutations) m[1]!].where(RegExp(r'\$\d\$\d').hasMatch), isEmpty);
  });
}
