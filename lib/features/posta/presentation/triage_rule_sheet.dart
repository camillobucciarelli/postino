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
import '../../../core/presentation/rules/rule_traits_text.dart';
import '../../../design_system/design_system.dart';
import '../../../i18n/strings.g.dart';

/// Opens the whole form of a new Regola of an Account over the page, filled in with `content`; `waiting` says how many
/// cards still to do a Regola would take. Completes when the form is closed and its save is over: with what was
/// saved, or why it was not; null when nothing was to save.
typedef OpenRuleForm = Future<Result<RuleContent>?> Function(
  String accountId,
  RuleContent content, {
  required int Function(RuleContent rule) waiting,
});

/// A Regola created from the sheet, with the cards it takes.
typedef TriageRuleCreated = ({RuleContent rule, List<InboxEntry> cards});

/// Opens the sheet of the Regola that the Sessione di smistamento offers (#447): what it says in a sentence and how
/// many cards it takes, then «Crea», «Modifica» and «Annulla». Null when closed without a Regola; a failure stays on
/// it. Left while it saves, the save goes on: [onLate] hears of the Regola then, which takes no card.
Future<TriageRuleCreated?> openTriageRuleSheet(
  BuildContext context, {
  required Account account,
  required RuleContent rule,
  required List<InboxEntry> Function(RuleContent rule) cards,
  required List<Label> Function() labels,
  required OpenRuleForm onOpenForm,
  required void Function(RuleContent rule) onLate,
}) => showPostinoDialog<TriageRuleCreated>(
  context,
  title: context.t.regole.create,
  child: _RuleSheet(account: account, rule: rule, cards: cards, labels: labels, onOpenForm: onOpenForm, onLate: onLate),
);

class const _RuleSheet({
  required final Account account,
  required final RuleContent rule,

  /// The cards still to do that a Regola takes, and the Etichette of the Account; both read signals.
  required final List<InboxEntry> Function(RuleContent rule) cards,
  required final List<Label> Function() labels,
  required final OpenRuleForm onOpenForm,
  required final void Function(RuleContent rule) onLate,
}) extends StatefulWidget {
  @override
  State<_RuleSheet> createState() => _RuleSheetState();
}

class _RuleSheetState() extends State<_RuleSheet> {
  final _repository = GetIt.I<RulesRepository>();
  late final _known = streamSignal(() => _repository.watch(widget.account.id));
  late final _outlook = rulesOfOutlook(widget.account.provider);

  /// «Crea» or the form is at work.
  var _saving = false;
  Failure? _failure;

  /// Outlook only, where not even the list can be read without the permission: whether it is missing, and why it did
  /// not come.
  var _consent = false;
  Failure? _refused;
  Future<Result<void>>? _asked;

  @override
  void initState() {
    super.initState();
    if (_outlook) unawaited(_check());
  }

  @override
  void dispose() {
    _known.dispose();
    super.dispose();
  }

  Future<void> _check() async {
    final read = await _repository.refresh(widget.account.id);
    if (mounted && read is Err<void> && read.failure is RulesScopeFailure) setState(() => _consent = true);
  }

  Future<void> _allow() async {
    final asked = _asked = _repository.allow(widget.account.id);
    final allowed = await asked;
    // Asked again meanwhile, as when the first page was closed without an answer: the new one tells.
    if (!mounted || !identical(_asked, asked)) return;
    setState(() {
      _consent = allowed is! Ok;
      _refused = switch (allowed) {
        Ok() || Err(failure: RulesScopeFailure()) => null,
        Err(:final failure) => failure,
      };
    });
  }

  void _create() {
    // At once: these are the cards counted on the sheet.
    final cards = widget.cards(widget.rule);
    unawaited(
      _save(
        _repository
            .save(widget.account.id, widget.rule)
            .then(
              (saved) => switch (saved) {
                Ok() => Ok(widget.rule),
                Err(:final failure) => Err(failure),
              },
            ),
        cards: cards,
      ),
    );
  }

  void _edit() =>
      unawaited(_save(widget.onOpenForm(widget.account.id, widget.rule, waiting: (rule) => widget.cards(rule).length)));

  /// Waits for [saving], and closes with the Regola and the [cards] it takes, by default those of now.
  Future<void> _save(Future<Result<RuleContent>?> saving, {List<InboxEntry>? cards}) async {
    final route = ModalRoute.of(context)!;
    final navigator = Navigator.of(context);
    setState(() {
      _saving = true;
      _failure = null;
    });
    final saved = await saving;
    // Closed meanwhile (still on screen while it leaves).
    if (!mounted || !route.isActive) {
      if (saved case Ok(:final value)) widget.onLate(value);
      return;
    }
    switch (saved) {
      case Ok(:final value):
        final created = (rule: value, cards: cards ?? widget.cards(value));
        // Another page may be over it by now: only the sheet goes.
        route.isCurrent ? navigator.pop(created) : navigator.removeRoute(route, created);
      case Err(:final failure):
        setState(() {
          _saving = false;
          if (_outlook && failure is RulesScopeFailure) {
            _consent = true;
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
      final rule = widget.rule;
      final count = widget.cards(rule).length;
      final stopped = (_known.value.value ?? const <MailRule>[]).any((r) => r.enabled && r.stops);
      final ready = !_saving && !_consent;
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
                if (_outlook && rule.star) muted(t.regole.starOutlook),
                muted(_outlook ? t.regole.noteOutlook : t.regole.note),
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
          if (_consent)
            PostinoBanner(
              key: const ValueKey('triage-rule-consent'),
              tone: _refused == null ? PostinoBannerTone.info : PostinoBannerTone.warning,
              title: t.regole.consentTitle,
              message: switch (_refused) {
                final f? => ruleFailureText(t, provider, f),
                null => t.regole.consentBody,
              },
              actionLabel: t.regole.consentAction,
              onAction: () => unawaited(_allow()),
              spaced: false,
            ),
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
