import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:get_it/get_it.dart';

import '../../../core/domain/access_code.dart';
import '../../../core/domain/inbox_repository.dart';
import '../../../core/domain/message_access_code.dart';
import '../../../core/domain/platform_services.dart';
import '../../../core/domain/settings_repository.dart';
import 'copy_access_code.dart';
import 'message_list.dart';
import 'posta_shortcuts.dart';

/// The Codici di accesso of the rows (#466): the one of a row's latest message, within the hour it arrived, and its
/// copy. A row stops offering it while the list is on screen, without waiting for a sync.
mixin AccessCodeRows on State<MessageList> {
  /// Whether copying deletes the message, for what the screen reader says.
  bool deletesCopiedCode = true;
  StreamSubscription<bool>? _setting;

  /// Runs while a row offers a code; [_offered] says whether one did since its last tick.
  StreamSubscription<void>? _expiry;
  bool _offered = false;

  @override
  void initState() {
    super.initState();
    _setting = GetIt.I<SettingsRepository>().watchDeletesCopiedCode().listen((v) {
      if (v != deletesCopiedCode) setState(() => deletesCopiedCode = v);
    });
  }

  @override
  void dispose() {
    unawaited(_setting?.cancel());
    unawaited(_expiry?.cancel());
    super.dispose();
  }

  /// The code [entry]'s row offers at [now], which also keeps the clock running that takes it away; none on a Bozza or a queued Inviati row (its Conversazione is its
  /// Message-ID).
  AccessCode? offeredCode(InboxEntry entry, DateTime now) {
    final InboxEntry(:message, :account) = entry;
    if (message.conversationId.startsWith('<') || !offersAccessCode(message, now)) return null;
    final code = accessCodeOf(message, self: account.address, labelIds: entry.ownLabelIds);
    if (code != null) {
      _offered = true;
      _expiry ??= GetIt.I<Clock>().every(const Duration(minutes: 1)).listen((_) => _tick());
    }
    return code;
  }

  void _tick() {
    if (!_offered) {
      unawaited(_expiry?.cancel());
      _expiry = null;
      return;
    }
    setState(() => _offered = false);
  }

  /// Copies [code] of [entry]: through the Conversazione when it is open beside the list, which then moves the
  /// selection on or closes.
  void copyRowCode(InboxEntry entry, AccessCode code) {
    final InboxEntry(:message, :account) = entry;
    final act = widget.cursor?.act;
    if (widget.selected == (account.id, message.conversationId) && act != null) return act(PostaAction.copyCode);
    unawaited(copyAccessCode(context, accountId: account.id, messageId: message.id, code: code));
  }
}
