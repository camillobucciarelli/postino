import 'dart:async';

import 'package:flutter/widgets.dart';

import '../../../core/domain/mail_action.dart';
import 'act_on_conversation.dart';
import 'snooze_picker.dart';

/// Posticipa on a row of the list (menu, swipe, `b`): the picker anchored to [row], then [actOnRow] with the momento
/// chosen; true then. On closing the focus goes back to [returnFocus].
Future<bool> snoozeRow(
  BuildContext row,
  String accountId,
  String conversationId, {
  required FocusNode? returnFocus,
  void Function(MailAction action)? onOpenAct,
  String? view,
}) async {
  final until = await pickSnoozeOf(row, accountId, conversationId, returnFocus: returnFocus);
  if (until == null || !row.mounted) return false;
  actOnRow(row, accountId, conversationId, Snooze(until), onOpenAct: onOpenAct, view: view);
  return true;
}
