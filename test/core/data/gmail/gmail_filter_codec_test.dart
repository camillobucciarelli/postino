import 'package:flutter_test/flutter_test.dart';
import 'package:postino/core/data/gmail/gmail_filter_codec.dart';
import 'package:postino/core/domain/rules/rule_content.dart';
import 'package:postino/core/domain/rules/rule_trait.dart';

Map<String, dynamic> _filter(Map<String, dynamic> criteria, Map<String, dynamic> action) => {
  'id': 'f1',
  'criteria': criteria,
  'action': action,
};

void main() {
  final contents = [
    RuleContent(
      from: '@acme.com',
      to: 'me@x.it',
      subject: 'fattura marzo',
      hasAttachment: true,
      labelId: 'Label_1',
      archive: true,
      star: true,
      markRead: true,
    ),
    RuleContent(from: 'a@b.it', delete: true),
    RuleContent(hasAttachment: true, star: true),
  ];

  test('every Regola of Postino comes back from Gmail the same, and editable', () {
    for (final c in contents) {
      final rule = ruleOfFilter({'id': 'f1', ...filterOf(c)});
      expect(rule.editable, isTrue);
      expect(rule.content, c);
    }
  });

  test('the order of the labels and the empty fields do not matter', () {
    final rule = ruleOfFilter(
      _filter(
        {'from': 'a@b.it', 'query': '', 'excludeChats': false, 'size': 0, 'sizeComparison': 'unspecified'},
        {
          'removeLabelIds': ['UNREAD', 'INBOX'],
          'addLabelIds': ['STARRED', 'Label_1'],
        },
      ),
    );
    expect(rule.editable, isTrue);
  });

  test('a filter Postino cannot say whole is never editable', () {
    const star = {
      'addLabelIds': ['STARRED'],
    };
    final from = {'from': 'a@b.it'};
    for (final (criteria, action) in <(Map<String, dynamic>, Map<String, dynamic>)>[
      ({'query': 'preventivo OR offerta'}, star),
      ({...from, 'negatedQuery': 'x'}, star),
      ({...from, 'size': 1000, 'sizeComparison': 'larger'}, star),
      ({...from, 'excludeChats': true}, star),
      ({...from, 'newFieldOfGoogle': 'x'}, star),
      ({'from': 'a@b.it, c@d.it'}, star),
      ({'from': 'newsletter'}, star),
      ({'subject': 'a OR b'}, star),
      ({}, star),
      (from, {}),
      (from, {...star, 'forward': 'z@z.it'}),
      (from, {...star, 'newActionOfGoogle': true}),
      (
        from,
        {
          'addLabelIds': ['Label_1', 'Label_2'],
        },
      ),
      (
        from,
        {
          'addLabelIds': ['IMPORTANT'],
        },
      ),
      (
        from,
        {
          'removeLabelIds': ['SPAM'],
        },
      ),
      (
        from,
        {
          'addLabelIds': ['TRASH', 'STARRED'],
        },
      ),
    ]) {
      expect(ruleOfFilter(_filter(criteria, action)).editable, isFalse, reason: '$criteria $action');
    }
  });

  test('what Postino cannot change it still tells', () {
    final rule = ruleOfFilter(_filter({'query': 'a OR b'}, {'forward': 'z@z.it'}));
    expect(rule.conditions, const [RuleTrait(RuleTraitKind.words, 'a OR b')]);
    expect(rule.actions, const [RuleTrait(RuleTraitKind.forward, 'z@z.it')]);
  });

  test('the search for the mail already there says the same as the filter', () {
    expect(
      filterQuery(contents.first),
      'from:@acme.com {to:me@x.it cc:me@x.it bcc:me@x.it} subject:"fattura marzo" has:attachment',
    );
  });
}
