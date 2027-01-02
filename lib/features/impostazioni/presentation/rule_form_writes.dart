import 'package:flutter/widgets.dart';
import 'package:get_it/get_it.dart';

import '../../../core/domain/account.dart';
import '../../../core/domain/result.dart';
import '../../../core/domain/rules/mail_rule.dart';
import '../../../core/domain/rules/rule_content.dart';
import '../../../core/domain/rules/rule_saved.dart';
import '../../../core/domain/rules/rules_repository.dart';
import '../../../core/presentation/rules/rule_failure_text.dart';
import '../../../core/presentation/rules/rules_confirm.dart';
import '../../../i18n/strings.g.dart';
import 'rule_write.dart';
import 'rule_writes.dart';

/// The writes of the form of a Regola: one at a time, with what the form says meanwhile and after. The form goes away
/// once, at the end of a write or before it, and then the list tells how it went.
mixin RuleFormWrites<T extends StatefulWidget> on State<T> {
  final repository = GetIt.I<RulesRepository>();
  final _writes = GetIt.I<RuleWrites>();

  /// What is running, for the banner; null when idle.
  String? busy;
  ({String title, String message})? error;

  /// The write under way: leaving does not stop it.
  RuleWrite? writing;
  var _closed = false;

  Account get account;

  /// The Regola in the form; null for a new one.
  MailRule? get rule;

  /// Hears of each save as it starts.
  void onSaving(RuleContent content);

  /// The form is over, with the write that ended or goes on without it.
  void onClosed(RuleWrite? write);

  /// Once: the write may end while the page is going away.
  void close([RuleWrite? write]) {
    if (_closed) return;
    _closed = true;
    onClosed(write);
  }

  void fail(String title, String message) => setState(() {
    busy = null;
    error = (title: title, message: message);
  });

  /// Saves [content] and applies it to the messages [ids]; if the server needs the user to confirm first, asks and saves
  /// again. Annulla leaves the form as it is, with nothing more written.
  Future<void> store(RuleContent content, List<String> ids, {RulesConfirmFailure? confirmed}) async {
    final t = context.t.regole;
    onSaving(content);
    final needed = await _write(
      t.saving,
      t.failedTitle,
      repository.save(account.id, content, replacing: rule, messageIds: ids, confirmed: confirmed),
      content: content,
    );
    if (needed == null || !mounted) return;
    if (await confirmRulesSave(context, needed) && mounted) await store(content, ids, confirmed: needed);
  }

  Future<void> remove(MailRule rule) async {
    final t = context.t.regole;
    await _write(
      t.deleting,
      t.deleteFailedTitle,
      repository
          .delete(account.id, rule)
          .then(
            (r) => switch (r) {
              Ok() => const Ok(RuleSaved()),
              Err(:final failure) => Err(failure),
            },
          ),
    );
  }

  /// Runs a write to its end; what it asks the user to confirm, if it stopped at that.
  Future<RulesConfirmFailure?> _write(
    String doing,
    String failedTitle,
    Future<Result<RuleSaved>> result, {
    RuleContent? content,
  }) async {
    final write = (result: result, content: content, doing: doing, failedTitle: failedTitle);
    _writes.started(account.id, write);
    setState(() {
      writing = write;
      busy = doing;
      error = null;
    });
    final outcome = await result;
    // Left meanwhile, even if still on screen while it goes: nothing to ask or say here.
    if (!mounted || _closed) return null;
    writing = null;
    switch (outcome) {
      case Ok():
        close(write);
      case Err(failure: final RulesConfirmFailure needed):
        _writes.said(account.id);
        setState(() => busy = null);
        return needed;
      case Err(:final failure):
        _writes.said(account.id);
        fail(failedTitle, ruleFailureText(context.t, account.provider, failure));
    }
    return null;
  }
}
