// The Regole of an Outlook Account through the repository (#445): changed where they are, read only with a permission.
import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:postino/core/data/oauth/oauth_tokens.dart';
import 'package:postino/core/domain/account.dart';
import 'package:postino/core/domain/result.dart';
import 'package:postino/core/domain/rules/mail_rule.dart';
import 'package:postino/core/domain/rules/rule_content.dart';
import 'package:postino/core/domain/rules/rule_saved.dart';
import 'package:postino/core/domain/rules/rule_trait.dart';
import 'package:postino/core/domain/rules/rules_backend.dart';
import 'package:postino/core/domain/rules/rules_repository.dart';
import 'package:postino/main.dart';

import '../../../support/fake_rules_backend.dart';
import '../../../support/harness.dart';

final _mine = MailRule.of('r1', RuleContent(from: 'a@b.it', star: true), stops: true);
const _off = MailRule(
  id: 'r2',
  conditions: [RuleTrait(RuleTraitKind.from, 'c@d.it')],
  actions: [RuleTrait(RuleTraitKind.delete)],
  editable: false,
  enabled: false,
);

void main() {
  late Harness h;
  late FakeOutlookRules backend;
  RulesRepository rules() => getIt<RulesRepository>();
  Future<List<MailRule>?> known() => rules().watch('a1').first;

  setUp(() async {
    h = await Harness.create();
    await h.addAccount('a1', provider: ProviderKind.microsoft);
    h.microsoft.address = 'a1@example.com';
    backend = FakeOutlookRules([_mine, _off]);
    getIt.registerSingleton<RulesBackend>(backend, instanceName: 'a1');
  });

  test('the copy keeps whether each is active and stops the next ones', () async {
    await rules().refresh('a1');
    expect(await known(), [_mine, _off]);
  });

  test('an edit changes it where it is: never two', () async {
    await rules().refresh('a1');
    final content = RuleContent(from: 'a@b.it', markRead: true);
    final saved = await rules().save('a1', content, replacing: _mine);
    expect((saved as Ok<RuleSaved>).value, const RuleSaved());
    expect(backend.log, ['update r1']);
    expect(await known(), [MailRule.of('r1', content, stops: true), _off]);
  });

  test('an edit refused leaves the list as it was', () async {
    await rules().refresh('a1');
    backend.createFailure = const NotFoundFailure();
    expect(
      await rules().save('a1', RuleContent(from: 'a@b.it', markRead: true), replacing: _mine),
      isA<Err<RuleSaved>>(),
    );
    expect(await known(), [_mine, _off]);
  });

  test('the permission is asked only by «Consenti», then the list is read', () async {
    backend.readable = () => h.microsoft.runs > 0;
    expect((await rules().refresh('a1') as Err<void>).failure, isA<RulesScopeFailure>());
    expect(h.microsoft.runs, 0);
    final asked = rules().allow('a1');
    expect(rules().allowing('a1'), isNotNull);
    expect(await asked, isA<Ok<void>>());
    expect(rules().allowing('a1'), isNull);
    expect(h.microsoft.runs, 1);
    expect(await rules().refresh('a1'), isA<Ok<void>>());
    expect((h.microsoft.lastLoginHint, h.microsoft.lastRules, h.consent.runs), ('a1@example.com', true, 0));
    expect(await known(), [_mine, _off]);
    final tokens = await OAuthTokens.read(h.keychain, 'a1');
    expect(tokens!.scopes, containsAll(['Mail.ReadWrite', 'Mail.Send', 'MailboxSettings.ReadWrite']));
  });

  test('asked again, the browser opens again, and the first answer does not hide the second', () async {
    final first = Completer<void>();
    final second = Completer<void>();
    h.microsoft.gate = first.future;
    final one = rules().allow('a1');
    await pumpEventQueue();
    h.microsoft.gate = second.future;
    final two = rules().allow('a1');
    first.complete();
    await one;
    expect(rules().allowing('a1'), same(two));
    second.complete();
    await two;
    expect(rules().allowing('a1'), isNull);
    expect(h.microsoft.runs, 2);
  });

  test('a write without the permission never opens the browser', () async {
    backend.granted = () => false;
    final saved = await rules().save('a1', RuleContent(from: 'x@y.it', star: true));
    expect((saved as Err).failure, isA<RulesScopeFailure>());
    expect((await rules().delete('a1', _mine) as Err).failure, isA<RulesScopeFailure>());
    expect(h.microsoft.runs, 0);
  });

  test('refused, the Account keeps its tokens', () async {
    await OAuthTokens(access: 'a', refresh: 'r', expiresAt: DateTime.utc(2030)).write(h.keychain, 'a1');
    h.microsoft.failure = const AdminConsentFailure();
    expect((await rules().allow('a1') as Err<void>).failure, isA<AdminConsentFailure>());
    expect((await OAuthTokens.read(h.keychain, 'a1'))!.refresh, 'r');
  });
}
