import 'package:flutter/widgets.dart';
import 'package:signals_flutter/signals_flutter.dart';

import '../../../core/domain/account.dart';
import '../../../core/presentation/accounts_signal.dart';
import '../../../design_system/design_system.dart';
import '../../../i18n/strings.g.dart';
import 'new_draft.dart';
import 'posta_shortcuts.dart';

/// The «Scrivi» button over a list, and the `c` shortcut through [cursor]: a new Bozza from [accountId]
/// (the open Account), else the first Account by position. [onWrite] gets the Account and the fresh
/// Message-ID: routing is the caller's. Hidden, and the key idle, without an Account.
class const WriteFab({
  super.key,
  final String? accountId,
  final ListCursor? cursor,
  required final void Function(String accountId, String messageId) onWrite,
}) extends StatefulWidget {
  @override
  State<WriteFab> createState() => _WriteFabState();
}

class _WriteFabState() extends State<WriteFab> with AccountsSignal, NewDraft {
  List<Account> get _accounts => accounts.value.value ?? const [];

  @override
  void initState() {
    super.initState();
    widget.cursor?.write = _write;
  }

  @override
  void dispose() {
    if (widget.cursor?.write == _write) widget.cursor!.write = null;
    super.dispose();
  }

  void _write() => writeNew(widget.accountId, widget.onWrite);

  @override
  Widget build(BuildContext context) => SignalBuilder(
    builder: (context) => _accounts.isEmpty
        ? const SizedBox.shrink()
        : PostinoFab(label: context.t.composizione.write, icon: PostinoIcons.pencil, onPressed: _write),
  );
}
