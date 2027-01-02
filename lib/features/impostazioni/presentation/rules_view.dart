import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:get_it/get_it.dart';
import 'package:signals_flutter/signals_flutter.dart';

import '../../../core/domain/account.dart';
import '../../../core/domain/message.dart';
import '../../../core/domain/platform_services.dart';
import '../../../core/domain/result.dart';
import '../../../core/domain/rules/mail_rule.dart';
import '../../../core/domain/rules/rule_saved.dart';
import '../../../core/domain/rules/rules_repository.dart';
import '../../../core/domain/rules/rules_status.dart';
import '../../../core/presentation/account_label.dart';
import '../../../core/presentation/accounts_signal.dart';
import '../../../core/presentation/rules/rule_provider.dart';
import '../../../core/presentation/rules/rule_texts.dart';
import '../../../core/presentation/rules/rule_traits_text.dart';
import '../../../core/presentation/rules/rules_confirm.dart';
import '../../../core/presentation/rules/rules_consent.dart';
import '../../../design_system/design_system.dart';
import '../../../i18n/strings.g.dart';
import 'change_rules_server.dart';
import 'escape_to_go_back.dart';
import 'rule_write.dart';
import 'rule_writes.dart';
import 'rules_banners.dart';
import 'rules_elsewhere.dart';
import 'rules_labels.dart';
import 'rules_link_banner.dart';
import 'rules_server_section.dart';

/// Impostazioni › Account › Regole (#444): the Regole of [accountId] as they are on the Provider, then those that can be
/// changed only there. The latest list shows at once, read-only until it is read again (offline it stays so).
/// Routing is the caller's: [onOpenRule] opens the form of a Regola (null: a new one) and gives back the write it started.
class const RulesView({
  super.key,
  required final String accountId,
  required final VoidCallback onBack,
  required final Future<RuleWrite?> Function(MailRule? rule) onOpenRule,
}) extends StatefulWidget {
  @override
  State<RulesView> createState() => _RulesViewState();
}

class _RulesViewState() extends State<RulesView> with AccountsSignal {
  final _repository = GetIt.I<RulesRepository>();
  final _writes = GetIt.I<RuleWrites>();
  late final _rules = streamSignal(() => _repository.watch(widget.accountId));
  late final _labels = streamSignal(() => rulesLabels(widget.accountId));
  late final StreamSubscription<bool> _network;

  /// The outcome of the latest reading; null while the first one runs.
  Result<RulesStatus>? _read;
  var _reading = false;

  /// How many readings started or went out of date offline: only the latest one counts.
  var _reads = 0;

  /// The latest consent this page waits for, whether it was asked here, and why the permission did not come.
  Future<Result<void>>? _consent;
  var _asking = false;
  Failure? _refused;

  /// Whether «Riattiva» is at work (IMAP), and why the latest one did nothing.
  var _activating = false;
  Failure? _notActivated;

  /// The latest write, and how it went (null while it goes on).
  RuleWrite? _write;
  Result<RuleSaved>? _written;

  @override
  void initState() {
    super.initState();
    _network = GetIt.I<Connectivity>().onChanged.listen((online) {
      if (online) return unawaited(_refresh());
      _reads++;
      setState(() {
        _read = const Err(OfflineFailure());
        _reading = false;
      });
    });
    unawaited(_refresh());
    // Asked before the user left this page. «Consenti» stays on: a browser closed there never answers (loopback).
    if (_repository.allowing(widget.accountId) case final asked?) unawaited(_followConsent(asked));
    if (_writes.of(widget.accountId) case final write?) {
      _write = write;
      unawaited(_follow(write));
    }
  }

  @override
  void dispose() {
    if (_written != null) _writes.said(widget.accountId);
    unawaited(_network.cancel());
    _rules.dispose();
    _labels.dispose();
    super.dispose();
  }

  Future<void> _refresh() async {
    final reading = ++_reads;
    setState(() => _reading = true);
    final read = await _repository.refresh(widget.accountId);
    if (!mounted || reading != _reads) return;
    setState(() {
      _read = read;
      _reading = false;
    });
  }

  Future<void> _activate(RulesStatus status) async {
    if (_activating || status.foreign && !await confirmRulesActivation(context) || !mounted) return;
    setState(() {
      _activating = true;
      _notActivated = null;
    });
    final activated = await _repository.activate(widget.accountId, foreign: status.foreign);
    if (!mounted) return;
    if (activated case Err(:final failure)) setState(() => _notActivated = failure);
    // Refused too: the server may not be as it was shown.
    await _refresh();
    if (mounted) setState(() => _activating = false);
  }

  Future<void> _changeServer() async {
    if (!await changeRulesServer(context, widget.accountId) || !mounted) return;
    setState(() => _read = _notActivated = null);
    await _refresh();
  }

  void _allow() {
    setState(() => _asking = true);
    unawaited(_followConsent(_repository.allow(widget.accountId)));
  }

  Future<void> _followConsent(Future<Result<void>> asked) async {
    _consent = asked;
    final allowed = await asked;
    // Asked again meanwhile: the new one tells.
    if (!mounted || !identical(_consent, asked)) return;
    setState(() => _refused = rulesRefusal(allowed));
    if (allowed is Ok) await _refresh();
    if (mounted) setState(() => _asking = false);
  }

  Future<void> _open(MailRule? rule) async {
    _writes.said(widget.accountId);
    setState(() {
      _write = _written = null;
      _notActivated = null;
    });
    final write = await widget.onOpenRule(rule);
    if (!mounted) return;
    // A save that failed may have reached the Provider all the same: the list says what is there.
    if (write == null) return unawaited(_refresh());
    setState(() => _write = write);
    await _follow(write);
  }

  Future<void> _follow(RuleWrite write) async {
    final written = await write.result;
    if (!mounted) return;
    setState(() => _written = written);
    final stale = switch (written) {
      Err() || Ok(value: RuleSaved(oldKept: true)) => true,
      // A write may turn all the Regole on, and other programs off at any time: the page says what is so now.
      Ok() => (accounts.value.value ?? const <Account>[]).any(
        (a) => a.id == widget.accountId && rulesOnServer(a.provider),
      ),
    };
    if (stale) unawaited(_refresh());
  }

  @override
  Widget build(BuildContext context) => EscapeToGoBack(
    onBack: widget.onBack,
    child: SignalBuilder(
      builder: (context) {
        final t = context.t.regole;
        final all = accounts.value.value ?? const <Account>[];
        final account = all.where((a) => a.id == widget.accountId).firstOrNull;
        final provider = account?.provider ?? ProviderKind.gmail;
        final texts = RuleTexts.of(context.t, provider);
        final onServer = rulesOnServer(provider);
        final labels = _labels.value.value ?? const <Label>[];
        final rules = _rules.value.value;
        final status = switch (_read) {
          Ok(:final value) => value,
          _ => null,
        };
        final ready = status != null;
        // A Regola opened while it is being replaced would come back as a second one.
        final writable = ready && !_activating && (_write == null || _written != null);
        final web = account == null ? null : _repository.webPage(account);
        final mine = [...?rules?.where((r) => r.editable)];
        final others = [...?rules?.where((r) => !r.editable)];
        return PostinoSettingsPage(
          title: t.title,
          subtitle: account == null
              ? null
              : t.page(account: account.name, provider: providerName(context, account.provider)),
          account: account == null
              ? null
              : (color: PostinoAccountColor.values[account.color], initial: account.initial),
          onBack: widget.onBack,
          intro: texts.intro,
          sections: [
            RulesBanners(
              read: _read,
              reading: _reading,
              listed: rules != null,
              write: _write,
              written: _written,
              provider: provider,
              onRetry: () => unawaited(_refresh()),
              onAllow: _asking ? null : _allow,
              refused: _refused,
              onServer: () => unawaited(_changeServer()),
            ),
            if (status != null)
              RulesLinkBanner(
                status: status,
                hasRules: mine.isNotEmpty,
                provider: provider,
                activating: _activating,
                failure: _notActivated,
                onActivate: () => unawaited(_activate(status)),
              ),
            if (rules == null && _read == null)
              Padding(
                padding: const EdgeInsets.only(top: PostinoSpacing.s6),
                child: Center(child: PostinoSpinner(label: t.loading)),
              ),
            if (rules != null || ready)
              PostinoSettingsSection(
                title: t.listTitle(account: account?.name ?? ''),
                children: [
                  if (mine.isEmpty)
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: PostinoSpacing.s4),
                      child: PostinoSelectable(
                        child: Text(t.empty, style: PostinoText.preview.copyWith(color: context.pc.inkMuted)),
                      ),
                    ),
                  for (final r in mine) _row(context, r, labels, onTap: writable ? () => unawaited(_open(r)) : null),
                ],
              ),
            Container(
              padding: const EdgeInsets.fromLTRB(PostinoSpacing.s4, PostinoSpacing.s4, PostinoSpacing.s4, 0),
              alignment: AlignmentDirectional.centerStart,
              child: PostinoButton(
                key: const ValueKey('rule-new'),
                label: t.create,
                icon: PostinoIcons.plus,
                variant: PostinoButtonVariant.secondary,
                onPressed: writable && status.takesNew ? () => unawaited(_open(null)) : null,
              ),
            ),
            if (others.isNotEmpty)
              PostinoSettingsSection(
                title: texts.othersTitle,
                children: [
                  if (onServer) const RulesElsewhere(),
                  for (final r in others)
                    if (!onServer)
                      _row(
                        context,
                        r,
                        labels,
                        externalHint: texts.othersHint,
                        onTap: web == null || !ready ? null : () => unawaited(GetIt.I<LinkOpener>().open(web)),
                      ),
                ],
              ),
            if (onServer) RulesServerSection(accountId: widget.accountId, onChange: () => unawaited(_changeServer())),
          ],
        );
      },
    ),
  );

  Widget _row(
    BuildContext context,
    MailRule rule,
    List<Label> labels, {
    required VoidCallback? onTap,
    String? externalHint,
  }) => PostinoSettingsItem(
    key: ValueKey('rule-${rule.id}'),
    title: ruleTraitsText(context.t, rule.conditions, labels, separator: ' · '),
    subtitle: [
      if (!rule.enabled) context.t.regole.disabled,
      ruleTraitsText(context.t, rule.actions, labels, separator: ', '),
    ].join(' · '),
    externalHint: externalHint,
    onTap: onTap,
  );
}
