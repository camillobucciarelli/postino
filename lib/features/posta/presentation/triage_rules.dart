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
import '../../../core/domain/rules/rule_match.dart';
import '../../../core/domain/rules/rules_repository.dart';
import '../../../core/domain/rules/rules_status.dart';
import '../../../core/presentation/rules/rule_failure_text.dart';
import '../../../core/presentation/rules/rule_texts.dart';
import '../../../core/presentation/rules/rule_traits_text.dart';
import '../../../design_system/design_system.dart';
import '../../../i18n/strings.g.dart';
import '../domain/inbox_sections.dart';
import '../domain/triage_rule.dart';
import '../domain/triage_session.dart';
import 'triage_rule_act.dart';
import 'triage_rule_sheet.dart';
import 'triage_undo.dart';

typedef _Offer = ({TriageRule rule, Account account});

/// «Crea una Regola per questo mittente?» in the Sessione di smistamento (#447): offered over the card after the same
/// Azione twice on a sender, until it is closed or another card goes; once for each Regola in a Sessione.
mixin TriageRules on TriageUndo {
  final _rules = GetIt.I<RulesRepository>();
  late final _labels = streamSignal(() => GetIt.I<InboxRepository>().watchAllLabels());

  /// The Regola on offer, with the Account it is for.
  _Offer? _offer;

  /// The Regole not to offer again: seen already, or still being saved.
  final _offered = <TriageRule>{};

  /// The Account of the Regola whose cards an Annulla has just brought back: says that it is still on the Provider.
  Account? _stays;

  /// How many times [propose] ran: only the latest one may offer.
  var _proposals = 0;

  /// [card] as it is in the view now; null once it left.
  InboxEntry? live(InboxEntry card);

  /// Whether [card] is still da leggere in the view.
  bool still(InboxEntry card);

  /// [what] was done: says so, then the card in front or the end, which has the focus.
  void arrived(String what);

  /// Notes that the Sessione went past [card], or that it did not.
  void notePassed(InboxEntry card, {required bool passed});

  /// The focus without a card: on the page.
  void focusFront();

  @override
  void dispose() {
    _labels.dispose();
    super.dispose();
  }

  /// After a step: the offer before it was not taken, and its Regole may be the next.
  void propose(Account account) {
    _offer = _stays = null;
    unawaited(_propose(account, ++_proposals));
  }

  Future<void> _propose(Account account, int proposal) async {
    final due = session!.repeated.where((r) => !_offered.contains(r)).toList();
    if (due.isEmpty || !_rules.supports(account)) return;
    // An IMAP server may not take Regole, or not this one: then there is nothing to offer.
    final status = await _rules.status(account.id);
    if (status is! Ok<RulesStatus> || !status.value.takesNew) return;
    final known = await _rules.watch(account.id).first ?? const <MailRule>[];
    if (!mounted || proposal != _proposals) return;
    final rule = due.where((r) => !r.isAmong(known) && status.value.does(r.content)).firstOrNull;
    if (rule == null) return;
    setState(() => _offer = (rule: rule, account: account));
    _offered.add(rule);
  }

  @override
  void undo() {
    if (!busy) _stays = null;
    super.undo();
  }

  /// After an Annulla: what was offered for the Azione taken back was neither closed nor ignored.
  void withdraw() {
    _proposals++;
    if (_offer case final offer?) _offered.remove(offer.rule);
    _offer = null;
  }

  void _dismiss() {
    setState(() => _offer = _stays = null);
    focusFront();
  }

  /// The cards still to do that [rule] takes in [account], as they are now.
  List<InboxEntry> _taken(Account account, RuleContent rule) {
    final session = this.session;
    if (!mounted || session == null) return const [];
    final content = _rules.kept(account.id, rule);
    return [
      for (final card in session.left)
        // The one in front may have been read meanwhile, by «leggi tutto».
        if (live(card) case final now? when now.account.id == account.id && (card == session.current || still(card)))
          if (ruleMatchesOn(account.provider, content, now.message)) now,
    ];
  }

  Future<void> _create() async {
    final offer = _offer;
    if (offer == null || busy) return;
    final (:rule, :account) = offer;
    setState(() => busy = true);
    TriageRuleCreated? created;
    RuleSaving? saving;
    final navigator = Navigator.of(context);
    try {
      created = await openTriageRuleSheet(
        context,
        account: account,
        rule: rule.content,
        cards: (rule) => _taken(account, rule),
        labels: () => _labelsOf(account.id),
        onOpenForm: widget.onOpenRuleForm,
        onSaving: (s) => saving = s,
      );
    } finally {
      if (mounted) setState(() => busy = false);
    }
    if (created case (:final rule, :final cards)?) {
      _created(TriageRule(account.id, rule), cards);
    } else if (saving case final saving?) {
      await _savedLate(offer, saving, navigator);
    }
  }

  /// [rule] is on the Provider: it takes [cards] out of the Sessione.
  void _created(TriageRule rule, List<InboxEntry> cards) {
    if (!mounted) return;
    final session = this.session!;
    final outcome = outcomeOf(rule.content);
    // The offer that had the focus goes; the summary takes it by itself only as it comes.
    if (session.current == null) focusFront();
    setState(() {
      _offer = _stays = null;
      _proposals++;
      session.created.add(rule);
      if (cards.isEmpty) return;
      final act = TriageRuleAct(rule.content, cards);
      final applied = act.apply();
      if (outcome.staysUnread) {
        for (final card in cards) {
          notePassed(card, passed: true);
        }
      }
      session.sweep(
        {for (final card in cards) keyOf(card)},
        outcome,
        still: still,
        undo: () async {
          await applied;
          if (!await act.undo()) return false;
          for (final card in cards) {
            notePassed(card, passed: false);
          }
          _stays = cards.first.account;
          return true;
        },
      );
    });
    arrived(context.t.smistamento.rule.created);
  }

  /// The sheet of [offer] was closed during its [saving]: a Regola that comes counts, but the user is on with the
  /// cards, or on another page. None moves and the focus stays; a message of the app says how it went, even without the
  /// Sessione. Until then it is not offered again: Outlook takes doubles.
  Future<void> _savedLate(_Offer offer, RuleSaving saving, NavigatorState navigator) async {
    final (:rule, :account) = offer;
    if (mounted) setState(() => _offer = null);
    final saved = await saving;
    if (mounted) {
      setState(() {
        switch (saved) {
          case Ok(:final value):
            session!.created.add(TriageRule(account.id, value));
          case _ when _offer == null && session!.repeats(rule):
            _offer = offer;
          case _:
            _offered.remove(rule);
        }
      });
    }
    final context = navigator.context;
    if (saved == null || !context.mounted) return;
    final t = context.t.smistamento.rule;
    PostinoSnackbar.queue(
      context,
      message: switch (saved) {
        Ok() => t.createdLate,
        Err(:final failure) => t.failedLate(reason: ruleFailureText(context.t, account.provider, failure)),
      },
      actionLabel: t.dismiss,
      onAction: () {},
    );
  }

  List<Label> _labelsOf(String accountId) => _labels.value.value?[accountId] ?? const [];

  /// [progress] and how many Regole were created, for the strip.
  String withRules(TriageSession session, String progress) => session.created.isEmpty
      ? progress
      : context.t.smistamento.rule.count(n: session.created.length, progress: progress);

  /// The Regole created, for the summary.
  List<PostinoTriageCreated> createdRules(TriageSession session) => [
    for (final TriageRule(:accountId, :content) in session.created)
      (
        title: ruleTraitsText(context.t, content.conditions, _labelsOf(accountId), separator: ' · '),
        detail: ruleTraitsText(context.t, content.actions, _labelsOf(accountId), separator: ', '),
      ),
  ];

  /// The banner of the offer, or that a Regola stays after Annulla. It never takes the focus; the screen reader hears it
  /// as it comes.
  Widget ruleBanner(BuildContext context) {
    final t = context.t.smistamento.rule;
    return PostinoReveal(
      contentKey: _offer?.rule ?? _stays,
      child: switch ((_offer, _stays)) {
        ((:final rule, :final account), _) => PostinoBanner(
          key: const ValueKey('triage-offer'),
          tone: PostinoBannerTone.info,
          icon: PostinoIcons.plus,
          title: t.offer,
          message: triageRuleSentence(context.t, rule.content, _labelsOf(account.id)),
          actionLabel: t.offerAction,
          onAction: () => unawaited(_create()),
          secondaryActionLabel: t.offerDismiss,
          onSecondaryAction: _dismiss,
          spaced: false,
        ),
        (null, final account?) => PostinoBanner(
          key: const ValueKey('triage-rule-stays'),
          tone: PostinoBannerTone.info,
          icon: PostinoIcons.check,
          title: RuleTexts.of(context.t, account.provider).stays,
          message: t.staysBody,
          actionLabel: t.dismiss,
          onAction: _dismiss,
          spaced: false,
        ),
        _ => null,
      },
    );
  }
}
