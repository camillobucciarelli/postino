import 'package:postino/core/data/sieve/sieve_rule_codec.dart';
import 'package:postino/core/domain/result.dart';
import 'package:postino/core/domain/rules/mail_rule.dart';
import 'package:postino/core/domain/rules/rule_content.dart';
import 'package:postino/core/domain/rules/rules_by_script.dart';
import 'package:postino/core/domain/rules/rules_status.dart';

import 'fake_rules_backend.dart';

/// The Regole of an IMAP Account in memory: [status] is what its server answers, until [activate] makes it run them.
class FakeSieveRules([super.rules]) extends FakeOutlookRules implements RulesByScript {
  RulesStatus status = const RulesStatus(link: RulesLink.on);
  Failure? activateFailure;

  /// A Regola is written, but the server refuses to run the script.
  bool refuseToRun = false;

  /// How many times the server was asked.
  int reads = 0;

  @override
  RuleContent kept(RuleContent content) => SieveRuleCodec.kept(content);

  @override
  Future<Result<({List<MailRule> rules, RulesStatus status})>> read() async {
    reads++;
    return switch (await list()) {
      Ok(:final value) => Ok((rules: value, status: status)),
      Err(:final failure) => Err(failure),
    };
  }

  @override
  Future<Result<MailRule>> create(RuleContent content) async {
    await writeGate;
    return switch (status.link) {
      RulesLink.on when refuseToRun => await _createOff(content),
      RulesLink.on => switch (rules.where((r) => r.content == content).firstOrNull) {
        // A double, as after a try that stopped halfway.
        final same? => Ok(same),
        null => await super.create(content),
      },
      RulesLink.confirm || RulesLink.off => Err(RulesConfirmFailure(foreign: status.foreign)),
      RulesLink.blocked || RulesLink.unreadable => const Err(RejectedFailure('no')),
    };
  }

  Future<Result<MailRule>> _createOff(RuleContent content) async {
    await super.create(content);
    status = RulesStatus(link: RulesLink.off, unsupported: status.unsupported);
    return const Err(RejectedFailure('no'));
  }

  @override
  Future<Result<void>> activate({required bool foreign}) async {
    if (activateFailure case final f?) return Err(f);
    if (status.foreign && !foreign) return const Err(RulesConfirmFailure(foreign: true));
    log.add('activate foreign: $foreign');
    status = status.running;
    return const Ok(null);
  }
}
