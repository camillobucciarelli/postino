import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:get_it/get_it.dart';
import 'package:signals_flutter/signals_flutter.dart';

import '../../../core/domain/account.dart';
import '../../../core/domain/inbox_repository.dart';
import '../../../core/domain/message.dart';
import '../../../core/domain/notification_labels.dart';
import '../../../core/domain/settings_repository.dart';
import '../../../core/presentation/account_label.dart';
import '../../../core/presentation/accounts_signal.dart';
import '../../../design_system/design_system.dart';
import '../../../i18n/strings.g.dart';
import 'escape_to_go_back.dart';

/// Impostazioni › Account › Notifiche (#413): one switch for each Etichetta that can notify on this device (the inbox,
/// Spam and the user's own; never Cestino, Bozze nor Inviati). Routing is the caller's: Esc and the back arrow call
/// [onBack].
class const NotificationLabelsView({super.key, required final String accountId, required final VoidCallback onBack})
    extends StatefulWidget {
  @override
  State<NotificationLabelsView> createState() => _NotificationLabelsViewState();
}

class _NotificationLabelsViewState() extends State<NotificationLabelsView> with AccountsSignal {
  late final _labels = streamSignal(() => GetIt.I<InboxRepository>().watchAllLabels());
  late final _chosen = streamSignal(() => GetIt.I<SettingsRepository>().watchNotificationLabels(widget.accountId));

  @override
  void dispose() {
    _labels.dispose();
    _chosen.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => EscapeToGoBack(
    onBack: widget.onBack,
    child: SignalBuilder(
      builder: (context) {
        final t = context.t.notificheEtichette;
        final all = accounts.value.value ?? const <Account>[];
        final account = all.where((a) => a.id == widget.accountId).firstOrNull;
        final name = account == null ? '' : accountLabel(context, account, all);
        final chosen = _chosen.value.value;
        final rows = [
          (id: inboxLabelId, name: context.t.postaInArrivo),
          (id: spamLabelId, name: t.spam),
          for (final l in _labels.value.value?[widget.accountId] ?? const <Label>[]) (id: l.id, name: l.name),
        ];
        return PostinoSettingsPage(
          title: t.title,
          subtitle: account == null ? null : t.page(account: name),
          account: account == null
              ? null
              : (color: PostinoAccountColor.values[account.color], initial: account.initial),
          onBack: widget.onBack,
          intro: t.intro,
          sections: [
            PostinoSettingsSection(
              title: t.labels,
              children: [
                for (final row in rows)
                  PostinoSwitchRow(
                    key: ValueKey('notification-label-${row.id}'),
                    title: row.name,
                    semanticsLabel: t.semantics(label: row.name, account: name),
                    value: (chosen ?? notificationLabelsDefault).contains(row.id),
                    // Disabled until the choice is read: a tap would not say what it changes.
                    onChanged: chosen == null
                        ? null
                        : (on) => unawaited(
                            GetIt.I<SettingsRepository>().setNotificationLabel(widget.accountId, row.id, enabled: on),
                          ),
                  ),
              ],
            ),
          ],
        );
      },
    ),
  );
}
