import 'package:postino/core/domain/result.dart';
import 'package:postino/core/domain/rules/rules_by_script.dart';
import 'package:postino/core/domain/rules/rules_status.dart';

/// Only the status of [RulesByScript.read].
Future<Result<RulesStatus>> statusOf(RulesByScript rules) async => switch (await rules.read()) {
  Ok(:final value) => Ok(value.status),
  Err(:final failure) => Err(failure),
};
