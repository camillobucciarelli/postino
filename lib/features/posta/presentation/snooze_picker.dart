import 'package:flutter/widgets.dart';
import 'package:get_it/get_it.dart';

import '../../../core/domain/account.dart';
import '../../../core/domain/accounts_repository.dart';
import '../../../core/domain/inbox_repository.dart';
import '../../../core/domain/message.dart';
import '../../../core/domain/platform_services.dart';
import '../../../core/domain/snooze_times.dart';
import '../../../core/domain/snooze_times_repository.dart';
import '../../../design_system/design_system.dart';
import '../../../i18n/strings.g.dart';
import 'snooze_words.dart';

/// Whether a Conversazione with [messages] can be posticipata: one is in the posta in arrivo, or waits already, and its
/// momento can follow it on [provider].
bool canSnooze(Iterable<Message> messages, ProviderKind? provider) =>
    _inInbox(messages) && messages.every((m) => m.keepsConversation(provider));

bool _inInbox(Iterable<Message> messages) =>
    messages.any((m) => m.labelIds.contains(inboxLabelId) || m.labelIds.contains(snoozedLabelId));

/// [pickSnooze] for a Conversazione of a list, which may show ones that are not in the posta in arrivo: those say why
/// they cannot be posticipate, as one whose momento would be lost, and the answer is null.
Future<DateTime?> pickSnoozeOf(
  BuildContext anchor,
  String accountId,
  String conversationId, {
  FocusNode? returnFocus,
}) async {
  final messages = [
    for (final m in await GetIt.I<InboxRepository>().watchConversation(accountId, conversationId).first) m.message,
  ];
  final accounts = await GetIt.I<AccountsRepository>().watchAccounts().first;
  if (!anchor.mounted) return null;
  if (!canSnooze(messages, accounts.where((a) => a.id == accountId).firstOrNull?.provider)) {
    _say(anchor, _inInbox(messages) ? anchor.t.posticipa.noMessageId : anchor.t.posticipa.notInInbox);
    return null;
  }
  return pickSnooze(anchor, returnFocus: returnFocus);
}

/// Asks when a Conversazione comes back (#443), with the picker anchored to [anchor]; null when closed without a
/// choice: nothing happens then. On closing the focus goes back to [returnFocus].
Future<DateTime?> pickSnooze(BuildContext anchor, {FocusNode? returnFocus}) async {
  final times = await GetIt.I<SnoozeTimesRepository>().watch().first;
  if (!anchor.mounted) return null;
  final t = anchor.t.posticipa;
  final clock = GetIt.I<Clock>();
  final locale = Localizations.localeOf(anchor).languageCode;
  final choice = await showPostinoPopover<({DateTime? until})>(
    anchor,
    label: t.title,
    barrierLabel: t.close,
    returnFocus: returnFocus,
    builder: (context) => PostinoSnoozePicker(
      title: t.title,
      options: [
        for (final (choice, until) in snoozeChoices(clock.now().toLocal(), times))
          PostinoSnoozeOption(
            icon: PostinoIcons.clock,
            label: switch (choice) {
              SnoozeChoice.tonight => t.tonight,
              SnoozeChoice.tomorrowNight => t.tomorrowNight,
              SnoozeChoice.tomorrow => t.tomorrow,
              SnoozeChoice.monday => t.monday,
            },
            time: snoozeTime(until, clock.now(), locale),
            onTap: () => Navigator.of(context).pop((until: until)),
          ),
        PostinoSnoozeOption(
          icon: PostinoIcons.calendar,
          label: t.pick,
          onTap: () => Navigator.of(context).pop((until: null)),
        ),
      ],
    ),
  );
  if (choice == null || !anchor.mounted) return null;
  final now = clock.now().toLocal();
  final until =
      choice.until ??
      await showPostinoDateTimePicker(
        anchor,
        earliest: now,
        // The next whole hour: never one already past.
        initial: DateTime(now.year, now.month, now.day, now.hour + 1),
        title: t.pickTitle,
        confirmLabel: t.confirm,
        cancelLabel: t.cancel,
      );
  if (until == null) return null;
  // Picked in the past, or the picker stayed open until then.
  if (!until.isAfter(clock.now())) {
    if (anchor.mounted) _say(anchor, t.past);
    return null;
  }
  return until.toUtc();
}

/// Why nothing was posticipato.
void _say(BuildContext context, String message) =>
    PostinoSnackbar.show(context, message: message, actionLabel: context.t.posticipa.dismiss, onAction: () {});
