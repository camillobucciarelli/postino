import 'package:flutter/widgets.dart';

import '../../../core/domain/account.dart';
import '../../../core/domain/message.dart' show newMessageId;
import '../../../core/presentation/accounts_signal.dart';

/// A new Bozza, as «Scrivi» and `c` start it (ADR 0014): from the open Account, else the first by position.
mixin NewDraft<T extends StatefulWidget> on AccountsSignal<T> {
  @override
  @mustCallSuper
  void initState() {
    super.initState();
    // The signal is lazy, and not every page draws the Accounts: read now, the first `c` finds them.
    accounts.value;
  }

  /// Gives [onWrite] the Account and a fresh Message-ID: routing is the caller's. [openId]: the open Account, null in a
  /// view of them all. Does nothing without an Account.
  void writeNew(String? openId, void Function(String accountId, String messageId) onWrite) {
    final all = accounts.value.value ?? const <Account>[];
    final a = all.where((a) => a.id == openId).firstOrNull ?? all.firstOrNull;
    if (a != null) onWrite(a.id, newMessageId(a.address));
  }
}
