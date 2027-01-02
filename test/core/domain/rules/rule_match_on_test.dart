import 'package:flutter_test/flutter_test.dart';
import 'package:postino/core/domain/account.dart';
import 'package:postino/core/domain/rules/rule_content.dart';
import 'package:postino/core/domain/rules/rule_match.dart';

import '../../../support/fake_mail_provider.dart';

void main() {
  test('each Provider reads the subject in its own way', () {
    bool takes(ProviderKind p, String rule, String subject) =>
        ruleMatchesOn(p, RuleContent(subject: rule, star: true), msg('1', subject: subject));
    // Whole words on Gmail, text anywhere on the others.
    expect(
      [
        for (final p in ProviderKind.values)
          if (takes(p, 'avv', 'AVVISO')) p.name,
      ],
      ['microsoft', 'icloud', 'imap'],
    );
    // Sieve folds the ASCII letters only.
    expect(takes(ProviderKind.microsoft, 'città', 'CITTÀ'), isTrue);
    expect(takes(ProviderKind.imap, 'città', 'CITTÀ'), isFalse);
    expect(takes(ProviderKind.imap, 'città', 'CITTà'), isTrue);
  });
}
