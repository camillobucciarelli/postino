import '../../../core/domain/result.dart';
import '../../../core/domain/rules/rule_content.dart';
import '../../../core/domain/rules/rule_saved.dart';

/// A save or a deletion under way: the user may leave the form before it ends, and the list says how it went.
/// `content` is what a save writes, null for a deletion; `doing` is what is said while it runs; `failedTitle` opens
/// what is said when it fails.
typedef RuleWrite = ({Future<Result<RuleSaved>> result, RuleContent? content, String doing, String failedTitle});
