import 'package:postino/core/data/microsoft/graph_rule_codec.dart';
import 'package:postino/core/domain/result.dart';
import 'package:postino/core/domain/rules/mail_rule.dart';
import 'package:postino/core/domain/rules/rule_content.dart';
import 'package:postino/core/domain/rules/rules_backend.dart';
import 'package:postino/core/domain/rules/rules_in_place.dart';

/// The Regole of an Account in memory. The failures answer every call of their kind until taken away; without
/// [granted] a write is a [RulesScopeFailure].
class FakeRulesBackend([List<MailRule> rules = const []]) implements RulesBackend {
  this : rules = [...rules];

  final List<MailRule> rules;

  /// The messages in the posta in arrivo that match any Regola.
  List<String> inbox = const [];

  /// What the writes did, in order.
  final log = <String>[];
  final applied = <String>[];

  /// Whether the Account may write; asked at each write.
  bool Function() granted = () => true;
  Failure? listFailure;
  Failure? createFailure;
  Failure? deleteFailure;
  Failure? applyFailure;

  /// A Regola is created, and the answer never comes.
  bool loseCreateAnswer = false;

  /// A Regola is deleted, and the answer never comes.
  bool loseDeleteAnswer = false;

  /// While set, [list] waits for it before answering what it read.
  Future<void>? listGate;

  /// While set, the writes and the search for the mail wait for them.
  Future<void>? writeGate;
  Future<void>? matchingGate;

  /// Runs while the Regola is being applied to the mail.
  Future<void> Function()? onApply;
  int _next = 1;

  /// Whether the Account may read the list; asked at each reading (Outlook).
  bool Function() readable = () => true;

  Result<T>? _refused<T>(Failure? failure) => switch ((granted(), failure)) {
    (false, _) => const Err(RulesScopeFailure()),
    (_, final f?) => Err(f),
    _ => null,
  };

  @override
  bool get writesAskPermission => true;

  @override
  RuleContent kept(RuleContent content) => content;

  @override
  Future<Result<List<MailRule>>> list() async {
    final read = [...rules];
    await listGate;
    if (!readable()) return const Err(RulesScopeFailure());
    return switch (listFailure) {
      final f? => Err(f),
      null => Ok(read),
    };
  }

  @override
  Future<Result<MailRule>> create(RuleContent content) async {
    await writeGate;
    if (_refused<MailRule>(createFailure) case final no?) return no;
    final rule = MailRule.of('new${_next++}', content);
    log.add('create ${rule.id}');
    rules.add(rule);
    return loseCreateAnswer ? const Err(OfflineFailure()) : Ok(rule);
  }

  @override
  Future<Result<void>> delete(String id) async {
    if (_refused<void>(deleteFailure) case final no?) return no;
    log.add('delete $id');
    rules.removeWhere((r) => r.id == id);
    return loseDeleteAnswer ? const Err(OfflineFailure()) : const Ok(null);
  }

  @override
  Future<Result<List<String>>> matching(RuleContent content) async {
    await matchingGate;
    return Ok(inbox);
  }

  @override
  Future<Result<void>> apply(RuleContent content, List<String> messageIds) async {
    await onApply?.call();
    if (applyFailure case final f?) return Err(f);
    applied.addAll(messageIds);
    return const Ok(null);
  }
}

/// The Regole of an Outlook Account in memory: an edit changes one where it is.
class FakeOutlookRules([super.rules]) extends FakeRulesBackend implements RulesInPlace {
  @override
  bool get writesAskPermission => false;

  @override
  RuleContent kept(RuleContent content) => GraphRuleCodec.kept(content);

  @override
  Future<Result<MailRule>> update(String id, RuleContent content) async {
    await writeGate;
    if (_refused<MailRule>(createFailure) case final no?) return no;
    log.add('update $id');
    final at = rules.indexWhere((r) => r.id == id);
    return Ok(rules[at] = MailRule.of(id, content, stops: rules[at].stops));
  }
}
