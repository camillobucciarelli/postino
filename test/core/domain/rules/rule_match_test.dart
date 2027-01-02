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
  bool matches(RuleContent rule) => ruleMatches(rule, mail, wholeWords: false);

  test('the sender: an exact address, or a domain with its subdomains only without «@»', () {
    expect(matches(RuleContent(from: 'ada@acme.com')), isTrue);
    expect(matches(RuleContent(from: 'da@acme.com')), isFalse);
    expect(matches(RuleContent(from: '@acme.com')), isTrue);
    expect(matches(RuleContent(from: 'acme.com')), isTrue);
    expect(matches(RuleContent(from: 'me.com')), isFalse);
    expect(ruleMatches(RuleContent(from: 'acme.com'), msg('2', from: 'a@news.acme.com'), wholeWords: false), isTrue);
    expect(ruleMatches(RuleContent(from: '@acme.com'), msg('2', from: 'a@news.acme.com'), wholeWords: false), isFalse);
  });

  test('every condition must hold; none matches nothing', () {
    expect(matches(RuleContent(to: 'team@x.it', subject: 'FATTURA', hasAttachment: true)), isTrue);
    expect(matches(RuleContent(from: 'ada@acme.com', subject: 'aprile')), isFalse);
    expect(
      ruleMatches(RuleContent(subject: 'x', hasAttachment: true), msg('2', subject: 'x'), wholeWords: false),
      isFalse,
    );
    expect(matches(RuleContent(archive: true)), isFalse);
  });

  test('the subject: its text anywhere, or its whole words in a row', () {
    bool has(String subject, {required bool wholeWords, String of = 'Re: Fattura di marzo, è tardi'}) => ruleMatches(
      RuleContent(subject: subject),
      msg('2', subject: of),
      wholeWords: wholeWords,
    );
    for (final (subject, anywhere, whole) in const [
      ('fattura', true, true),
      ('fatt', true, false),
      ('di  MARZO', true, true),
      ('fattura marzo', false, false),
      ('marzo di', false, false),
      ('marzo, è', true, true),
      ('tard', true, false),
      ('!', false, false),
    ]) {
      expect(has(subject, wholeWords: false), anywhere, reason: subject);
      expect(has(subject, wholeWords: true), whole, reason: subject);
    }
    final shout = msg('3', from: 'ADÀ@X.it', subject: 'Una CITTÀ');
    for (final (rule, all, ascii) in [
      (RuleContent(subject: 'città'), true, false),
      (RuleContent(subject: 'una cittÀ'), true, true),
      (RuleContent(from: 'adà@x.it'), true, false),
      (RuleContent(from: 'adÀ@x.it'), true, true),
    ]) {
      expect(ruleMatches(rule, shout, wholeWords: false), all);
      expect(ruleMatches(rule, shout, wholeWords: false, asciiCase: true), ascii);
    }
    expect(has('citta', wholeWords: true, of: 'Città'), isFalse);
    expect(has(',', wholeWords: true, of: 'a, b'), isFalse, reason: 'no word to find');
  });
}
