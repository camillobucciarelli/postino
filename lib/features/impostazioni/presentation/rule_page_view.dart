import 'package:flutter/widgets.dart';
import 'package:get_it/get_it.dart';
import 'package:signals_flutter/signals_flutter.dart';

import '../../../core/domain/account.dart';
import '../../../core/domain/rules/rule_content.dart';
import '../../../core/domain/rules/rules_repository.dart';
import '../../../core/presentation/accounts_signal.dart';
import '../../../design_system/design_system.dart';
import '../../../i18n/strings.g.dart';
import 'escape_to_go_back.dart';
import 'rule_form_view.dart';
import 'rule_write.dart';

/// The page of the form (#444): waits for the Account and the known Regole, then shows the form of [ruleId] (null: a new
/// one), or says that it is no longer there. [onClose] goes back to the list, with the write that the form started.
class const RulePageView({
  super.key,
  required final String accountId,
  required final void Function([RuleWrite? write]) onClose,
  final String? ruleId,

  /// For a new Regola, what the form is filled in with.
  final RuleContent? prefilled,

  /// From the Sessione di smistamento (#447), how many of its cards a Regola would take.
  final int Function(RuleContent rule)? waiting,

  /// Hears of each save of the form as it starts.
  final void Function(RuleContent rule)? onSaving,
}) extends StatefulWidget {
  @override
  State<RulePageView> createState() => _RulePageViewState();
}

class _RulePageViewState() extends State<RulePageView> with AccountsSignal {
  late final _rules = streamSignal(() => GetIt.I<RulesRepository>().watch(widget.accountId));
  Widget? _form;

  @override
  void dispose() {
    _rules.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => SignalBuilder(
    builder: (context) {
      // Once: the Regola changes under the form while it saves.
      if (_form case final form?) return form;
      final t = context.t.regole;
      final account = (accounts.value.value ?? const <Account>[]).where((a) => a.id == widget.accountId).firstOrNull;
      final known = _rules.value;
      final rule = known.value?.where((r) => r.id == widget.ruleId && r.editable).firstOrNull;
      if (account != null && known.hasValue && (widget.ruleId == null || rule != null)) {
        return _form = RuleFormView(
          account: account,
          rule: rule,
          others: known.value ?? const [],
          prefilled: widget.prefilled,
          waiting: widget.waiting,
          onSaving: widget.onSaving,
          onClose: widget.onClose,
        );
      }
      return EscapeToGoBack(
        onBack: widget.onClose,
        child: PostinoSettingsPage(
          title: widget.ruleId == null ? t.create : t.edit,
          onBack: widget.onClose,
          intro: account != null && known.hasValue ? t.gone : null,
          sections: const [],
        ),
      );
    },
  );
}
