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
import '../../../core/domain/rules/rules_repository.dart';
import '../../../core/presentation/rules/rule_failure_text.dart';
import '../../../core/presentation/rules/rule_provider.dart';
import '../../../core/presentation/rules/rule_texts.dart';
import '../../../core/presentation/rules/rule_traits_text.dart';
import '../../../core/presentation/rules/rules_confirm.dart';
import '../../../design_system/design_system.dart';
import '../../../i18n/strings.g.dart';
import '../domain/inbox_sections.dart';
import 'triage_rule_consent.dart';

/// Opens the whole form of a new Regola of an Account over the page, filled in with `content`; `waiting` says how many
/// cards still to do a Regola would take, `onSaving` hears of each save as it starts. Completes when the form is
/// closed and its save is over: with what was saved, or why it was not; null when nothing was to save.
typedef OpenRuleForm = Future<Result<RuleContent>?> Function(
  String accountId,
  RuleContent content, {
  required int Function(RuleContent rule) waiting,
  required void Function(RuleContent rule) onSaving,
});

/// A Regola created from the sheet, with the cards it takes.
typedef TriageRuleCreated = ({RuleContent rule, List<InboxEntry> cards});

/// A save under way: what it saved, or why not; null when there was nothing to save.
typedef RuleSaving = Future<Result<RuleContent>?>;

/// Opens the sheet of the Regola that the Sessione di smistamento offers (#447): what it says in a sentence and how
/// many cards it takes, then «Crea», «Modifica» and «Annulla». Null when closed without a Regola; a failure stays on
/// it. [onSaving] hears of each save as it starts, and null once it is over here: left while it saves, the save goes on.
Future<TriageRuleCreated?> openTriageRuleSheet(
  BuildContext context, {
  required Account account,
  required RuleContent rule,
  required List<InboxEntry> Function(RuleContent rule) cards,
  required List<Label> Function() labels,
  required OpenRuleForm onOpenForm,
  required void Function(RuleSaving? saving) onSaving,
}) => showPostinoDialog<TriageRuleCreated>(
  context,
  title: context.t.regole.create,
  child: _RuleSheet(
    account: account,
    rule: rule,
    cards: cards,
    labels: labels,
    onOpenForm: onOpenForm,
    onSaving: onSaving,
  ),
);

class const _RuleSheet({
  required final Account account,
  required final RuleContent rule,

  /// The cards still to do that a Regola takes, and the Etichette of the Account; both read signals.
  required final List<InboxEntry> Function(RuleContent rule) cards,
  required final List<Label> Function() labels,
  required final OpenRuleForm onOpenForm,
  required final void Function(RuleSaving? saving) onSaving,
}) extends StatefulWidget {
  @override
  State<_RuleSheet> createState() => _RuleSheetState();
}

class _RuleSheetState() extends State<_RuleSheet> with TriageRuleConsent {
  @override
  Account get account => widget.account;

  final _repository = GetIt.I<RulesRepository>();
  late final _known = streamSignal(() => _repository.watch(widget.account.id));
  late final _outlook = rulesOfOutlook(widget.account.provider);

  /// «Crea» or the form is at work.
  var _saving = false;

  /// The cards that the Regola took when its save started: no others leave, as they were not in the number shown.
  List<InboxEntry> _counted = const [];
  Failure? _failure;

  @override
  void dispose() {
    _known.dispose();
    super.dispose();
  }

  void _create({RulesConfirmFailure? confirmed}) {
    _counted = widget.cards(widget.rule);
    unawaited(
      _save(
        _repository
            .save(widget.account.id, widget.rule, confirmed: confirmed)
            .then(
              (saved) => switch (saved) {
                Ok() => Ok(widget.rule),
                Err(:final failure) => Err(failure),
              },
            ),
      ),
    );
  }

  void _edit() => unawaited(
    _save(
      widget.onOpenForm(
        widget.account.id,
        widget.rule,
        waiting: (rule) => widget.cards(rule).length,
        onSaving: (rule) => _counted = widget.cards(rule),
      ),
    ),
  );

  /// Waits for [saving], and closes with the Regola and the cards it takes now, only those among [_counted]: a
  /// message that came meanwhile may have taken one away from it.
  Future<void> _save(RuleSaving saving) async {
    final route = ModalRoute.of(context)!;
    final navigator = Navigator.of(context);
    setState(() {
      _saving = true;
      _failure = null;
    });
    widget.onSaving(saving);
    final saved = await saving;
    // Closed meanwhile (still on screen while it leaves): the Sessione tells how it went.
    if (!mounted || !route.isActive) return;
    widget.onSaving(null);
    switch (saved) {
      case Ok(:final value):
        final keys = _counted.map(keyOf).toSet();
        final created = (
          rule: value,
          cards: [
            for (final card in widget.cards(value))
              if (keys.contains(keyOf(card))) card,
          ],
        );
        // Another page may be over it by now: only the sheet goes.
        route.isCurrent ? navigator.pop(created) : navigator.removeRoute(route, created);
      case Err(failure: final RulesConfirmFailure needed):
        setState(() => _saving = false);
        // Annulla leaves the sheet as it was, with nothing written.
        if (await confirmRulesSave(context, needed) && mounted && !_saving) _create(confirmed: needed);
      case Err(:final failure):
        setState(() {
          _saving = false;
          if (_outlook && failure is RulesScopeFailure) {
            consentMissing = true;
          } else {
            _failure = failure;
          }
        });
      case null:
        setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) => SignalBuilder(
    builder: (context) {
      final t = context.t;
      final r = t.smistamento.rule;
      final provider = widget.account.provider;
      final texts = RuleTexts.of(t, provider);
      final rule = widget.rule;
      final count = widget.cards(rule).length;
      final stopped = (_known.value.value ?? const <MailRule>[]).any((r) => r.enabled && r.stops);
      final ready = !_saving && !consentMissing;
      Widget muted(String text) => Text(text, style: PostinoText.preview.copyWith(color: context.pc.inkMuted));
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: PostinoSpacing.s4,
        children: [
          PostinoSelectable(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: PostinoSpacing.s2,
              children: [
                Text(
                  triageRuleSentence(t, rule, widget.labels()),
                  key: const ValueKey('triage-rule-sentence'),
                  style: PostinoText.body.copyWith(color: context.pc.ink),
                ),
                if (rule.delete)
                  Text(
                    r.futureDeleted(sender: rule.from),
                    key: const ValueKey('triage-rule-deletes'),
                    style: PostinoText.preview.copyWith(color: context.pc.ink),
                  ),
                Text(
                  count == 0 ? r.noCards : r.cards(n: count),
                  key: const ValueKey('triage-rule-cards'),
                  style: PostinoText.preview.copyWith(color: context.pc.ink),
                ),
                if (texts.star case final star? when rule.star) muted(star),
                muted(texts.note),
              ],
            ),
          ),
          if (stopped)
            PostinoBanner(
              tone: PostinoBannerTone.warning,
              title: t.regole.stopsTitle,
              message: t.regole.stopsBody,
              spaced: false,
            ),
          if (consentMissing) consentBanner(),
          if (_saving)
            PostinoBanner(
              key: const ValueKey('triage-rule-saving'),
              tone: PostinoBannerTone.info,
              title: t.regole.saving,
              leading: PostinoSpinner(label: t.regole.saving),
              spaced: false,
            ),
          if (_failure case final f?)
            PostinoBanner(
              key: const ValueKey('triage-rule-error'),
              tone: PostinoBannerTone.danger,
              title: t.regole.failedTitle,
              message: ruleFailureText(t, provider, f),
              spaced: false,
            ),
          PostinoDialogActions(
            children: [
              PostinoButton(
                key: const ValueKey('triage-rule-cancel'),
                label: t.regole.cancel,
                variant: PostinoButtonVariant.ghost,
                autofocus: true,
                onPressed: () => Navigator.of(context).pop(),
              ),
              PostinoButton(
                key: const ValueKey('triage-rule-edit'),
                label: r.edit,
                variant: PostinoButtonVariant.ghost,
                onPressed: ready ? _edit : null,
              ),
              PostinoButton(
                key: const ValueKey('triage-rule-create'),
                label: r.create,
                // A second press before the next frame finds it still here.
                onPressed: ready ? () => _saving ? null : _create() : null,
              ),
            ],
          ),
        ],
      );
    },
  );
}

/// What a Regola on a sender says, in a sentence.
String triageRuleSentence(Translations t, RuleContent rule, List<Label> labels) => t.smistamento.rule.sentence(
  sender: rule.from,
  actions: ruleTraitsText(t, rule.actions, labels, separator: ', '),
);
