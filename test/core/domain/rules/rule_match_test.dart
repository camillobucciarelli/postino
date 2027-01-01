import 'package:flutter_test/flutter_test.dart';
import 'package:postino/core/domain/rules/rule_content.dart';
import 'package:postino/core/domain/rules/rule_match.dart';

import '../../../support/fake_mail_provider.dart';

void main() {
  final mail = msg(
    '1',
    from: 'Ada@Acme.com',
    to: ['Me <me@x.it>'],
    cc: ['team@x.it'],
    subject: 'Fattura di marzo',
    hasAttachments: true,
  );
  bool matches(RuleContent rule) => ruleMatches(rule, mail);

  test('the sender: an exact address, or a domain with its subdomains only without «@»', () {
    expect(matches(RuleContent(from: 'ada@acme.com')), isTrue);
    expect(matches(RuleContent(from: 'da@acme.com')), isFalse);
    expect(matches(RuleContent(from: '@acme.com')), isTrue);
    expect(matches(RuleContent(from: 'acme.com')), isTrue);
    expect(matches(RuleContent(from: 'me.com')), isFalse);
    expect(ruleMatches(RuleContent(from: 'acme.com'), msg('2', from: 'a@news.acme.com')), isTrue);
    expect(ruleMatches(RuleContent(from: '@acme.com'), msg('2', from: 'a@news.acme.com')), isFalse);
  });

  test('every condition must hold; none matches nothing', () {
    expect(matches(RuleContent(to: 'team@x.it', subject: 'FATTURA', hasAttachment: true)), isTrue);
    expect(matches(RuleContent(from: 'ada@acme.com', subject: 'aprile')), isFalse);
    expect(ruleMatches(RuleContent(subject: 'x', hasAttachment: true), msg('2', subject: 'x')), isFalse);
    expect(matches(RuleContent(archive: true)), isFalse);
  });
}
