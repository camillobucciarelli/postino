import '../../../core/domain/result.dart';
import '../../../core/domain/rules/rule_saved.dart';

/// A save or a deletion under way: the user may leave the form before it ends, and the list says how it went.
/// `doing` is what is said while it runs; `failedTitle` opens what is said when it fails.
typedef RuleWrite = ({Future<Result<RuleSaved>> result, String doing, String failedTitle});
