import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:get_it/get_it.dart';
import 'package:signals_flutter/signals_flutter.dart';

import '../../../core/domain/account.dart';
import '../../../core/domain/inbox_repository.dart';
import '../../../core/domain/message.dart';
import '../../../core/domain/result.dart';
import '../../../core/domain/rules/mail_rule.dart';
import '../../../core/domain/rules/rule_content.dart';
import '../../../core/domain/rules/rule_saved.dart';
import '../../../core/domain/rules/rule_text.dart';
import '../../../core/domain/rules/rules_repository.dart';
import '../../../core/presentation/account_label.dart';
import '../../../design_system/design_system.dart';
import '../../../i18n/strings.g.dart';
import 'escape_to_go_back.dart';
import 'rule_apply_dialog.dart';
import 'rule_failure_text.dart';
import 'rule_form_sections.dart';
import 'rule_traits_text.dart';

/// The form of a Regola of [account] (#444): [rule], or a new one. A failure leaves it as filled in; leaving with unsaved
/// changes asks first. [onClose] goes back to the list, with how the save went.
class const RuleFormView({
  super.key,
  required final Account account,
  required final MailRule? rule,

  /// The Regole known, to refuse a second one that says the same.
  required final List<MailRule> others,
  required final void Function([RuleSaved? saved]) onClose,
}) extends StatefulWidget {
  @override
  State<RuleFormView> createState() => _RuleFormViewState();
}

class _RuleFormViewState() extends State<RuleFormView> {
  final _repository = GetIt.I<RulesRepository>();
  late final _labels = streamSignal(() => GetIt.I<InboxRepository>().watchLabels(widget.account.id));
  late final RuleContent _initial = widget.rule?.content ?? RuleContent();
  late final _from = TextEditingController(text: _initial.from);
  late final _to = TextEditingController(text: _initial.to);
  late final _subject = TextEditingController(text: _initial.subject);

  /// The switches and the Etichetta; the texts are in their controllers.
  late RuleContent _choices = _initial;
  var _existing = false;

  /// After the first «Salva» the errors show, and follow what is typed.
  var _checked = false;

  /// What is running, for the banner; null when idle.
  String? _busy;
  ({String title, String message})? _error;

  @override
  void initState() {
    super.initState();
    for (final c in [_from, _to, _subject]) {
      c.addListener(() => setState(() => _error = null));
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
      conditions: c.conditions.isEmpty ? t.errorNoCondition : null,
      actions: c.actions.isEmpty ? t.errorNoAction : null,
    );
  }

  Future<void> _leave() async {
    // Nothing to discard while it saves: the save goes on.
    if (_dirty && _busy == null) {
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
    widget.onClose();
  }

  Future<void> _save() async {
    final t = context.t.regole;
    final content = _content;
    setState(() {
      _checked = true;
      _error = null;
    });
    final e = _errors(content);
    if ([e.from, e.to, e.subject, e.conditions, e.actions].nonNulls.isNotEmpty) return;
    if (widget.others.any((r) => r.editable && r.id != widget.rule?.id && r.content == content)) {
      return _fail(t.failedTitle, t.errorDuplicate);
    }
    var ids = const <String>[];
    if (_existing) {
      setState(() => _busy = t.counting);
      final found = await _repository.matching(widget.account.id, content);
      if (!mounted) return;
      switch (found) {
        case Err(:final failure):
          return _fail(t.failedTitle, ruleFailureText(context.t, failure));
        case Ok(:final value):
          ids = value;
      }
      setState(() => _busy = null);
      if (ids.isNotEmpty) {
        final apply = await confirmApplyRule(
          context,
          account: widget.account.name,
          count: ids.length,
          actions: ruleTraitsText(context.t, content.actions, _labels.value.value ?? const [], separator: ', '),
        );
        if (!mounted) return;
        if (apply == null) return;
        if (!apply) ids = const [];
      }
    }
    setState(() => _busy = t.saving);
    final result = await _repository.save(widget.account.id, content, replacing: widget.rule, messageIds: ids);
    if (!mounted) return;
    switch (result) {
      case Ok(:final value):
        widget.onClose(value);
      case Err(:final failure):
        _fail(t.failedTitle, ruleFailureText(context.t, failure));
    }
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
    setState(() {
      _busy = t.saving;
      _error = null;
    });
    final result = await _repository.delete(widget.account.id, rule);
    if (!mounted) return;
    switch (result) {
      case Ok():
        widget.onClose();
      case Err(:final failure):
        _fail(t.deleteFailedTitle, ruleFailureText(context.t, failure));
    }
  }

  void _fail(String title, String message) => setState(() {
    _busy = null;
    _error = (title: title, message: message);
  });

  @override
  Widget build(BuildContext context) => PopScope(
    // The system's Indietro asks too.
    canPop: !_dirty || _busy != null,
    onPopInvokedWithResult: (popped, _) => popped ? null : unawaited(_leave()),
    child: EscapeToGoBack(
      onBack: () => unawaited(_leave()),
      child: SignalBuilder(
        builder: (context) {
          final t = context.t.regole;
          final account = widget.account;
          final errors = _checked ? _errors(_content) : noRuleErrors;
          void choose(RuleContent choices) => setState(() {
            _choices = choices;
            _error = null;
          });
          return PostinoSettingsPage(
            title: widget.rule == null ? t.create : t.edit,
            subtitle: t.page(account: account.name, provider: providerName(context, account.provider)),
            account: (color: PostinoAccountColor.values[account.color], initial: account.initial),
            onBack: () => unawaited(_leave()),
            sections: [
              RuleConditionsSection(
                from: _from,
                to: _to,
                subject: _subject,
                choices: _choices,
                errors: errors,
                onChanged: choose,
              ),
              RuleActionsSection(
                account: account,
                labels: _labels.value.value ?? const <Label>[],
                choices: _choices,
                error: errors.actions,
                onChanged: choose,
              ),
              PostinoSettingsSection(
                title: t.existing,
                children: [
                  PostinoSwitchRow(
                    key: const ValueKey('rule-existing'),
                    title: t.existingSwitch,
                    description: t.existingBody,
                    value: _existing,
                    onChanged: (v) => setState(() => _existing = v),
                  ),
                ],
              ),
              _footer(context),
            ],
          );
        },
      ),
    ),
  );

  Widget _footer(BuildContext context) {
    final t = context.t.regole;
    final rule = widget.rule;
    final idle = _busy == null;
    return Padding(
      padding: const EdgeInsets.fromLTRB(PostinoSpacing.s4, PostinoSpacing.s6, PostinoSpacing.s4, 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: PostinoSpacing.s4,
        children: [
          PostinoSelectable(
            child: Text(t.note, style: PostinoText.preview.copyWith(color: context.pc.inkMuted)),
          ),
          if (_busy case final busy?)
            PostinoBanner(
              key: const ValueKey('rule-busy'),
              tone: PostinoBannerTone.info,
              title: busy,
              leading: PostinoSpinner(label: busy),
              spaced: false,
            ),
          if (_error case final e?)
            PostinoBanner(
              key: const ValueKey('rule-error'),
              tone: PostinoBannerTone.danger,
              title: e.title,
              message: e.message,
              spaced: false,
            ),
          PostinoDialogActions(
            children: [
              if (rule != null)
                PostinoButton(
                  key: const ValueKey('rule-delete'),
                  label: t.remove,
                  variant: PostinoButtonVariant.ghost,
                  onPressed: idle ? () => unawaited(_delete(rule)) : null,
                ),
              PostinoButton(label: t.cancel, variant: PostinoButtonVariant.ghost, onPressed: () => unawaited(_leave())),
              PostinoButton(
                key: const ValueKey('rule-save'),
                label: t.save,
                onPressed: idle ? () => unawaited(_save()) : null,
              ),
            ],
          ),
        ],
      ),
    );
  }
}
