import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:get_it/get_it.dart';
import 'package:signals_flutter/signals_flutter.dart';

import '../../../core/domain/account.dart';
import '../../../core/domain/inbox_repository.dart';
import '../../../core/domain/message.dart';
import '../../../core/domain/platform_services.dart';
import '../../../core/domain/result.dart';
import '../../../core/domain/rules/mail_rule.dart';
import '../../../core/domain/rules/rule_saved.dart';
import '../../../core/domain/rules/rules_repository.dart';
import '../../../core/presentation/account_label.dart';
import '../../../core/presentation/accounts_signal.dart';
import '../../../design_system/design_system.dart';
import '../../../i18n/strings.g.dart';
import 'escape_to_go_back.dart';
import 'rule_failure_text.dart';
import 'rule_traits_text.dart';

/// Impostazioni › Account › Regole (#444): the Regole of [accountId] as they are on the Provider, then those that can be
/// changed only there. The latest list shows at once, read-only until it is read again (offline it stays so).
/// Routing is the caller's: [onOpenRule] opens the form of a Regola (null: a new one) and gives back how it went.
class const RulesView({
  super.key,
  required final String accountId,
  required final VoidCallback onBack,
  required final Future<RuleSaved?> Function(MailRule? rule) onOpenRule,
}) extends StatefulWidget {
  @override
  State<RulesView> createState() => _RulesViewState();
}

class _RulesViewState() extends State<RulesView> with AccountsSignal {
  final _repository = GetIt.I<RulesRepository>();
  late final _rules = streamSignal(() => _repository.watch(widget.accountId));
  late final _labels = streamSignal(() => GetIt.I<InboxRepository>().watchLabels(widget.accountId));
  late final StreamSubscription<bool> _network;

  /// The outcome of the latest reading; null while the first one runs.
  Result<void>? _read;
  RuleSaved? _saved;

  @override
  void initState() {
    super.initState();
    _network = GetIt.I<Connectivity>().onChanged.listen((online) {
      if (online) return unawaited(_refresh());
      setState(() => _read = const Err(OfflineFailure()));
    });
    unawaited(_refresh());
  }

  @override
  void dispose() {
    unawaited(_network.cancel());
    _rules.dispose();
    _labels.dispose();
    super.dispose();
  }

  Future<void> _refresh() async {
    final read = await _repository.refresh(widget.accountId);
    if (mounted) setState(() => _read = read);
  }

  Future<void> _open(MailRule? rule) async {
    setState(() => _saved = null);
    final saved = await widget.onOpenRule(rule);
    if (mounted) setState(() => _saved = saved);
  }

  @override
  Widget build(BuildContext context) => EscapeToGoBack(
    onBack: widget.onBack,
    child: SignalBuilder(
      builder: (context) {
        final t = context.t.regole;
        final all = accounts.value.value ?? const <Account>[];
        final account = all.where((a) => a.id == widget.accountId).firstOrNull;
        final labels = _labels.value.value ?? const <Label>[];
        final rules = _rules.value.value;
        final ready = _read is Ok;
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
          intro: t.intro,
          sections: [
            ..._banners(context),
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
                  for (final r in mine) _row(context, r, labels, onTap: ready ? () => unawaited(_open(r)) : null),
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
                onPressed: ready ? () => unawaited(_open(null)) : null,
              ),
            ),
            if (others.isNotEmpty)
              PostinoSettingsSection(
                title: t.webTitle,
                children: [
                  for (final r in others)
                    _row(
                      context,
                      r,
                      labels,
                      externalHint: t.webHint,
                      onTap: web == null || !ready ? null : () => unawaited(GetIt.I<LinkOpener>().open(web)),
                    ),
                ],
              ),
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
    subtitle: ruleTraitsText(context.t, rule.actions, labels, separator: ', '),
    externalHint: externalHint,
    onTap: onTap,
  );

  List<Widget> _banners(BuildContext context) {
    final t = context.t.regole;
    final saved = _saved;
    return [
      if (_read case Err(:final failure))
        failure is OfflineFailure
            ? _spaced(
                PostinoBanner(
                  key: const ValueKey('rules-offline'),
                  tone: PostinoBannerTone.offline,
                  title: t.offlineTitle,
                  message: t.offlineBody,
                  actionLabel: t.retry,
                  onAction: () => unawaited(_refresh()),
                  spaced: false,
                ),
              )
            : _spaced(
                PostinoBanner(
                  key: const ValueKey('rules-failed'),
                  tone: PostinoBannerTone.warning,
                  title: t.loadFailedTitle,
                  message: t.loadFailedBody(reason: ruleFailureText(context.t, failure)),
                  actionLabel: t.retry,
                  onAction: () => unawaited(_refresh()),
                  spaced: false,
                ),
              ),
      if (saved != null && saved.oldKept)
        _spaced(
          PostinoBanner(
            key: const ValueKey('rule-old-kept'),
            tone: PostinoBannerTone.warning,
            title: t.oldKeptTitle,
            message: t.oldKeptBody,
            spaced: false,
          ),
        ),
      if (saved != null && saved.mailFailed)
        _spaced(
          PostinoBanner(
            key: const ValueKey('rule-mail-failed'),
            tone: PostinoBannerTone.warning,
            title: t.mailFailedTitle,
            message: t.mailFailedBody,
            spaced: false,
          ),
        ),
    ];
  }

  static Widget _spaced(Widget banner) => Padding(
    padding: const EdgeInsets.fromLTRB(PostinoSpacing.s4, PostinoSpacing.s4, PostinoSpacing.s4, 0),
    child: banner,
  );
}
