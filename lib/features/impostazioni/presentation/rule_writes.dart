import 'package:injectable/injectable.dart';

import 'rule_write.dart';

/// The latest write of the Regole of each Account, until the form or the list has said how it went: the user
/// may leave both before it ends (#444).
@lazySingleton
class RuleWrites() {
  final _latest = <String, RuleWrite>{};

  RuleWrite? of(String accountId) => _latest[accountId];

  void started(String accountId, RuleWrite write) => _latest[accountId] = write;

  void said(String accountId) => _latest.remove(accountId);
}
