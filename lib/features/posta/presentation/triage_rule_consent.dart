import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:get_it/get_it.dart';

import '../../../core/domain/account.dart';
import '../../../core/domain/result.dart';
import '../../../core/domain/rules/rules_repository.dart';
import '../../../core/presentation/rules/rule_provider.dart';
import '../../../core/presentation/rules/rules_consent.dart';

/// The permission for the Regole in the sheet of the Sessione (#447), on Outlook only: there not even the list can be
/// read without it, and a save does not ask.
mixin TriageRuleConsent<T extends StatefulWidget> on State<T> {
  Account get account;

  /// Whether it is missing, and why it did not come.
  var consentMissing = false;
  Failure? _refused;
  Future<Result<void>>? _asked;

  final _repository = GetIt.I<RulesRepository>();

  @override
  void initState() {
    super.initState();
    if (rulesOfOutlook(account.provider)) unawaited(_check());
  }

  /// Reads the list again: another Regola may stop this one.
  Future<void> _check() async {
    final read = await _repository.refresh(account.id);
    if (mounted && read is Err<void> && read.failure is RulesScopeFailure) setState(() => consentMissing = true);
  }

  Future<void> _allow() async {
    final asked = _asked = _repository.allow(account.id);
    final allowed = await asked;
    // Asked again meanwhile, as when the first page was closed without an answer: the new one tells.
    if (!mounted || !identical(_asked, asked)) return;
    setState(() {
      consentMissing = allowed is! Ok;
      _refused = rulesRefusal(allowed);
    });
    if (allowed is Ok) await _check();
  }

  Widget consentBanner() => rulesConsentBanner(
    context,
    key: const ValueKey('triage-rule-consent'),
    provider: account.provider,
    refused: _refused,
    onAllow: () => unawaited(_allow()),
  );
}
