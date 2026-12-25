import 'package:flutter_test/flutter_test.dart';
import 'package:postino/core/domain/rules/rule_content.dart';
import 'package:postino/core/domain/rules/rule_text.dart';
import 'package:postino/core/domain/rules/rule_trait.dart';

void main() {
  test('one address or one domain', () {
    for (final ok in ['ada@acme.com', 'ada.b+c@mail.acme.co.uk', '@acme.com', 'acme.com', 'no-reply@è-posta.it']) {
      expect(isAddressOrDomain(ok), isTrue, reason: ok);
    }
    for (final no in [
      '',
      'ada',
      'newsletter',
      'ada@acme',
      'ada@acme.com, bob@acme.com',
      'ada@acme.com OR bob@acme.com',
      '{ada@acme.com bob@acme.com}',
      '-ada@acme.com',
      '@-acme.com',
      '*@acme.com',
      'ada@@acme.com',
      'ada@acme..com',
      'Ada <ada@acme.com>',
      'in:spam.com',
    ]) {
      expect(isAddressOrDomain(no), isFalse, reason: no);
    }
  });

  test('plain words for the subject', () {
    for (final ok in ['fattura', 'Fattura n. 12', 'Orario', 'costi 10-20', 'or and']) {
      expect(isPlainSubject(ok), isTrue, reason: ok);
    }
    for (final no in ['', '"fattura"', 'a OR b', 'a AND b', '(a b)', '-fattura', 'fattura -bozza', 'a|b', '{a b}']) {
      expect(isPlainSubject(no), isFalse, reason: no);
    }
  });

  test('Elimina stands alone, and spaces do not count', () {
    final c = RuleContent(
      from: ' a@b.it ',
      subject: 'due   parole',
      labelId: 'L',
      archive: true,
      star: true,
      delete: true,
    );
    expect(c.actions, const [RuleTrait(RuleTraitKind.delete)]);
    expect(c.conditions, const [
      RuleTrait(RuleTraitKind.from, 'a@b.it'),
      RuleTrait(RuleTraitKind.subject, 'due parole'),
    ]);
  });
}
