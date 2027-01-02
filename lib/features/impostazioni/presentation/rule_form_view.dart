import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:signals_flutter/signals_flutter.dart';

import '../../../core/domain/account.dart';
import '../../../core/domain/message.dart';
import '../../../core/domain/result.dart';
import '../../../core/domain/rules/mail_rule.dart';
import '../../../core/domain/rules/rule_content.dart';
import '../../../core/domain/rules/rule_text.dart';
import '../../../core/domain/rules/rule_trait.dart';
import '../../../core/presentation/account_label.dart';
import '../../../core/presentation/rules/rule_failure_text.dart';
import '../../../core/presentation/rules/rule_texts.dart';
import '../../../core/presentation/rules/rule_traits_text.dart';
import '../../../design_system/design_system.dart';
import '../../../i18n/strings.g.dart';
import 'escape_to_go_back.dart';
import 'rule_actions_section.dart';
import 'rule_apply_dialog.dart';
import 'rule_conditions_section.dart';
import 'rule_form_errors.dart';
import 'rule_form_footer.dart';
import 'rule_form_writes.dart';
import 'rule_waiting_cards.dart';
import 'rule_write.dart';
import 'rules_labels.dart';

/// The form of a Regola of [account] (#444): [rule], or a new one. A failure leaves it as filled in; leaving with unsaved
/// changes asks first. [onClose] goes back to the list, with the write that ended or goes on without the form.
class const RuleFormView({
  super.key,
  required final Account account,
  required final MailRule? rule,

  /// The Regole known, to refuse a second one that says the same.
  required final List<MailRule> others,
  required final void Function([RuleWrite? write]) onClose,

  /// What a new one starts from, as if nothing was changed yet; null: from nothing.
  final RuleContent? prefilled,

  /// How many cards of the Sessione di smistamento that opened it a Regola takes (#447): said in place of the choice on
  /// the mail already there, which they stand for.
  final int Function(RuleContent rule)? waiting,

  /// Hears of each save as it starts.
  final void Function(RuleContent rule)? onSaving,
}) extends StatefulWidget {
  @override
  State<RuleFormView> createState() => _RuleFormViewState();
}

class _RuleFormViewState() extends State<RuleFormView> with RuleFormWrites {
  @override
  Account get account => widget.account;

  @override
  MailRule? get rule => widget.rule;

  @override
  void onSaving(RuleContent content) => widget.onSaving?.call(content);

  @override
  void onClosed(RuleWrite? write) => widget.onClose(write);

  late final _labels = streamSignal(() => rulesLabels(account.id));
  late final RuleContent _initial = rule?.content ?? widget.prefilled ?? RuleContent();
  late final _from = TextEditingController(text: _initial.from);
  late final _to = TextEditingController(text: _initial.to);
  late final _subject = TextEditingController(text: _initial.subject);

  /// The switches and the Etichetta; the texts are in their controllers.
  late RuleContent _choices = _initial;
  var _existing = false;

  /// What the Provider cannot do.
  var _unsupported = const <RuleTraitKind>{};

  /// After the first «Salva» the errors show, and follow what is typed.
  var _checked = false;

  /// How many times the count of the mail started or was given up: only the latest one goes on to save.
  var _counts = 0;

  @override
  void initState() {
    super.initState();
    for (final c in [_from, _to, _subject]) {
      c.addListener(() => setState(() => error = null));
    }
    unawaited(_readStatus());
  }

  /// At once from the list, which has just read it.
  Future<void> _readStatus() async {
    if (await repository.status(account.id) case Ok(:final value) when mounted) {
      setState(() => _unsupported = value.unsupported);
    }
  }

  @override
  void dispose() {
    _from.dispose();
    _to.dispose();
    _subject.dispose();
    _labels.dispose();
    super.dispose();
  }

  RuleContent get _content => RuleContent(
    from: _from.text,
    to: _to.text,
    subject: _subject.text,
    hasAttachment: _choices.hasAttachment,
    labelId: _choices.labelId,
    archive: _choices.archive,
    star: _choices.star,
    markRead: _choices.markRead,
    delete: _choices.delete,
  );

  bool get _dirty => _content != _initial || _existing;

  RuleFormErrors _errors(RuleContent c) {
    final t = context.t.regole;
    return (
      from: c.from.isEmpty || isAddressOrDomain(c.from) ? null : t.errorAddress,
      to: c.to.isEmpty || isAddressOrDomain(c.to) ? null : t.errorAddress,
      subject: c.subject.isEmpty || isPlainSubject(c.subject) ? null : t.errorSubject,
      conditions: c.conditions.isEmpty
          ? t.errorNoCondition
          : _unsupportedIn(c.conditions)
          ? t.errorUnsupportedCondition
          : null,
      actions: c.actions.isEmpty
          ? t.errorNoAction
          : _unsupportedIn(c.actions)
          ? t.errorUnsupportedAction
          : null,
    );
  }

  bool _unsupportedIn(List<RuleTrait> traits) => traits.any((t) => _unsupported.contains(t.kind));

  Future<void> _leave() async {
    // Nothing to discard while it saves: the save goes on, and the list says how it went.
    if (writing case final write?) return close(write);
    // The count of the mail stops here, so that no save starts behind the question.
    _counts++;
    if (busy != null) setState(() => busy = null);
    if (_dirty) {
      final t = context.t.regole;
      final discard = await showPostinoConfirmDialog(
        context,
        title: t.discardTitle,
        message: t.discardBody,
        confirmLabel: t.discard,
        cancelLabel: t.keepEditing,
      );
      if (!discard || !mounted) return;
    }
    close();
  }

  Future<void> _save() async {
    final t = context.t.regole;
    // As the Provider keeps it, or a double would go unseen: `acme.com` is `@acme.com` on Outlook.
    final content = repository.kept(account.id, _content);
    setState(() {
      _checked = true;
      error = null;
    });
    final e = _errors(content);
    // Said beside «Salva» too: the field may be out of sight.
    if ([e.from, e.to, e.subject, e.conditions, e.actions].nonNulls.firstOrNull case final first?) {
      return fail(t.failedTitle, first);
    }
    if (widget.others.any((r) => r.editable && r.id != rule?.id && r.content == content)) {
      return fail(t.failedTitle, t.errorDuplicate);
    }
    var ids = const <String>[];
    if (_existing) {
      final count = ++_counts;
      setState(() => busy = t.counting);
      final found = await repository.matching(account.id, content);
      if (!mounted || count != _counts) return;
      switch (found) {
        case Err(:final failure):
          return fail(t.failedTitle, ruleFailureText(context.t, account.provider, failure));
        case Ok(:final value):
          ids = value;
      }
      setState(() => busy = null);
      if (ids.isNotEmpty) {
        final apply = await confirmApplyRule(
          context,
          account: account.name,
          count: ids.length,
          actions: ruleTraitsText(context.t, content.actions, _labels.value.value ?? const [], separator: ', '),
        );
        if (!mounted) return;
        if (apply == null) return;
        if (!apply) ids = const [];
      }
    }
    await store(content, ids);
  }

  Future<void> _delete(MailRule rule) async {
    final t = context.t.regole;
    final confirmed = await showPostinoConfirmDialog(
      context,
      title: t.removeTitle,
      message: t.removeBody,
      confirmLabel: t.removeConfirm,
      cancelLabel: t.cancel,
    );
    if (!confirmed || !mounted) return;
    await remove(rule);
  }

  @override
  Widget build(BuildContext context) => PopScope(
    // The system's Indietro asks too.
    canPop: !_dirty && busy == null,
    onPopInvokedWithResult: (popped, _) => popped ? null : unawaited(_leave()),
    child: EscapeToGoBack(
      onBack: () => unawaited(_leave()),
      child: SignalBuilder(
        builder: (context) {
          final t = context.t.regole;
          final errors = _checked ? _errors(_content) : noRuleErrors;
          void choose(RuleContent choices) => setState(() {
            _choices = choices;
            error = null;
          });
          return PostinoSettingsPage(
            title: rule == null ? t.create : t.edit,
            subtitle: t.page(account: account.name, provider: providerName(context, account.provider)),
            account: (color: PostinoAccountColor.values[account.color], initial: account.initial),
            onBack: () => unawaited(_leave()),
            sections: [
              for (final section in [
                RuleConditionsSection(
                  from: _from,
                  to: _to,
                  subject: _subject,
                  choices: _choices,
                  unsupported: _unsupported,
                  errors: errors,
                  onChanged: choose,
                ),
                RuleActionsSection(
                  account: account,
                  labels: _labels.value.value ?? const <Label>[],
                  choices: _choices,
                  unsupported: _unsupported,
                  error: errors.actions,
                  onChanged: choose,
                ),
                PostinoSettingsSection(
                  title: t.existing,
                  children: [
                    if (widget.waiting case final waiting?)
                      RuleWaitingCards(count: waiting(_content))
                    else
                      PostinoSwitchRow(
                        key: const ValueKey('rule-existing'),
                        title: t.existingSwitch,
                        description: t.existingBody,
                        value: _existing,
                        onChanged: (v) => setState(() => _existing = v),
                      ),
                  ],
                ),
              ])
                // What is typed or opened while it saves would be lost, or closed in place of the page.
                ExcludeFocus(
                  excluding: busy != null,
                  child: IgnorePointer(ignoring: busy != null, child: section),
                ),
              RuleFormFooter(
                note: RuleTexts.of(context.t, account.provider).note,
                // A new one goes last (#445).
                warning: rule == null && widget.others.any((r) => r.enabled && r.stops)
                    ? (title: t.stopsTitle, message: t.stopsBody)
                    : null,
                busy: busy,
                error: error,
                onDelete: rule == null ? null : () => unawaited(_delete(rule!)),
                onCancel: () => unawaited(_leave()),
                onSave: () => unawaited(_save()),
              ),
            ],
          );
        },
      ),
    ),
  );
}
