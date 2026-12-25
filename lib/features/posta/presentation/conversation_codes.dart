import 'dart:async';

import 'package:get_it/get_it.dart';

import '../../../core/domain/access_code.dart';
import '../../../core/domain/inbox_repository.dart' show ConversationMessage;
import '../../../core/domain/message_access_code.dart';
import '../../../core/domain/settings_repository.dart';
import 'conversation_acting.dart';
import 'copy_access_code.dart';

/// The Codici di accesso of an open Conversazione (#466): each message's, however old, and its copy from the card,
/// the row of the Conversazione and the shortcut.
mixin ConversationCodes on ConversationActing {
  /// The address of the Account, null until the Accounts are known.
  String? get address;

  /// Whether copying deletes the message.
  bool deletesCopiedCode = true;
  StreamSubscription<bool>? _setting;

  /// A message is searched once, and again when its body comes.
  final _found = <(String, bool), AccessCode?>{};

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
    super.dispose();
  }

  /// The code of [m], if it has one.
  AccessCode? codeOf(ConversationMessage m) {
    final self = address;
    if (self == null) return null;
    return _found.putIfAbsent((m.message.id, m.body != null), () => accessCodeOf(m.message, self: self, body: m.body));
  }

  /// The latest code of the Conversazione; nothing when no message has one.
  @override
  void copyLatestCode() {
    for (final m in [...?shownMessages?.reversed]) {
      if (codeOf(m) case final code?) return unawaited(copyCode(m.message.id, code));
    }
  }

  /// Copies [code] of [messageId]. Its message deleted and no other left, the next Conversazione opens, or this one
  /// closes.
  Future<void> copyCode(String messageId, AccessCode code) async {
    final deleted = await copyAccessCode(context, accountId: widget.accountId, messageId: messageId, code: code);
    if (!deleted || !mounted) return;
    if (shownMessages?.any((m) => m.message.id != messageId) ?? false) return;
    leaveConversation();
  }
}
