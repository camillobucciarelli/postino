import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:get_it/get_it.dart';
import 'package:signals_flutter/signals_flutter.dart';

import '../../../core/domain/account.dart';
import '../../../core/domain/inbox_repository.dart';
import '../../../core/domain/mail_sync.dart';
import '../../../core/domain/message.dart' show trashLabelId;
import '../../../core/domain/platform_services.dart';
import '../../../core/presentation/account_label.dart';
import '../../../core/presentation/accounts_signal.dart';
import '../../../design_system/design_system.dart';
import '../../../i18n/strings.g.dart';
import 'empty_trash.dart';

/// «Svuota Cestino» above the list of the Cestino of [accountId] (#378), while it has a Conversazione or is being
/// emptied. Disabled, with the reason beside it, offline and with the Account Da ricollegare; while it empties, with
/// the progress: the engine knows, so it is so also when the view is left and opened again.
class const EmptyTrashRow(final String accountId, {super.key}) extends StatefulWidget {
  @override
  State<EmptyTrashRow> createState() => _EmptyTrashRowState();
}

class _EmptyTrashRowState() extends State<EmptyTrashRow> with AccountsSignal {
  final _connectivity = GetIt.I<Connectivity>();
  late final _online = streamSignal(
    () => _connectivity.onChanged,
    options: AsyncSignalOptions(initialValue: _connectivity.isOnline),
  );
  late final _emptying = streamSignal(() => GetIt.I<MailSync>().watchEmptyingTrash());
  late final _entries = streamSignal(() => GetIt.I<InboxRepository>().watchMessages(widget.accountId, trashLabelId));

  final _button = FocusNode(debugLabel: 'Svuota Cestino');

  /// Holds the focus once confirmed, when the button cannot and the rows may all go: it stays above the list, in the
  /// shortcuts, and Tab goes on from there. No stop of its own.
  final _place = FocusNode(debugLabel: 'Cestino', skipTraversal: true);

  @override
  void dispose() {
    _online.dispose();
    _emptying.dispose();
    _entries.dispose();
    _button.dispose();
    _place.dispose();
    super.dispose();
  }

  Future<void> _empty(String name) async {
    if (await emptyTrash(context, accountId: widget.accountId, name: name) && mounted) _place.requestFocus();
  }

  @override
  Widget build(BuildContext context) => Focus(
    focusNode: _place,
    includeSemantics: false,
    child: SignalBuilder(
      builder: (context) {
        final all = accounts.value.value ?? const <Account>[];
        final account = all.where((a) => a.id == widget.accountId).firstOrNull;
        final running = _emptying.value.value?.contains(widget.accountId) ?? false;
        final shown = account != null && (running || (_entries.value.value ?? const []).isNotEmpty);
        return PostinoReveal(child: shown ? _row(context, account, all, running: running) : null);
      },
    ),
  );

  Widget _row(BuildContext context, Account account, List<Account> all, {required bool running}) {
    final t = context.t;
    final reason = switch (account.status) {
      _ when running => t.svuotaCestino.running,
      _ when !(_online.value.value ?? true) => t.svuotaCestino.offline,
      AccountStatus.daRicollegare => t.daRicollegare.status,
      AccountStatus.attivo => null,
    };
    // Enlarged, or in a narrow pane, the reason goes under the button.
    return Wrap(
      key: const ValueKey('empty-trash'),
      crossAxisAlignment: WrapCrossAlignment.center,
      spacing: PostinoSpacing.s2,
      children: [
        PostinoButton(
          label: t.svuotaCestino.action,
          variant: PostinoButtonVariant.ghost,
          focusNode: _button,
          onPressed: reason == null ? () => unawaited(_empty(accountLabel(context, account, all))) : null,
        ),
        // A node of its own for the screen reader: or it merges with the status row above.
        if (running) Semantics(container: true, child: PostinoSpinner(label: t.svuotaCestino.running)),
        if (reason != null && !running)
          Semantics(
            container: true,
            child: PostinoSelectable(
              child: Text(reason, style: PostinoText.caption.copyWith(color: context.pc.inkMuted)),
            ),
          ),
      ],
    );
  }
}
