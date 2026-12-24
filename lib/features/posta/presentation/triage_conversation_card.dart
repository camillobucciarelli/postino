import 'package:flutter/widgets.dart';
import 'package:get_it/get_it.dart';

import '../../../core/domain/file_size.dart';
import '../../../core/domain/inbox_repository.dart';
import '../../../core/domain/mailbox.dart';
import '../../../core/domain/message.dart';
import '../../../core/domain/platform_services.dart';
import '../../../design_system/design_system.dart';
import '../../../i18n/strings.g.dart';
import 'attachment_chips.dart';
import 'message_time.dart';

/// The card of [entry]'s Conversazione in a Sessione di smistamento: its latest message, with the [attachments] known
/// here. Dragged, it shows [stamp].
PostinoTriageCard triageConversationCard(
  BuildContext context,
  InboxEntry entry, {
  required List<Attachment> attachments,
  PostinoSwipeAction? stamp,
  bool armed = false,
}) {
  final InboxEntry(message: m, account: a, :count) = entry;
  final t = context.t;
  final address = parseMailbox(m.from).address;
  final facts = [
    if (count > 1) t.list.messages(n: count),
    // Not downloaded yet, or attachments not known: only that there are.
    if (attachments.isEmpty && (m.hasAttachments ?? false)) t.smistamento.attachments,
  ];
  return PostinoTriageCard(
    account: (color: PostinoAccountColor.values[a.color], initial: a.initial),
    accountName: a.name,
    time: _time(context, m),
    sender: m.fromName ?? address,
    address: m.fromName == null ? null : address,
    subject: m.subject,
    preview: m.snippet,
    countLabel: facts.isEmpty ? null : facts.join(' · '),
    attachments: [
      for (final f in attachments)
        (
          name: attachmentName(f, t.conversazione),
          size: fileSize(f.size, Localizations.localeOf(context).languageCode),
        ),
    ],
    moreLabel: t.smistamento.open,
    stamp: stamp,
    armed: armed,
  );
}

/// What the screen reader says of [entry]'s card, in the order of its face.
String triageCardLabel(BuildContext context, InboxEntry entry) {
  final InboxEntry(message: m, account: a, :count) = entry;
  final t = context.t;
  return [
    m.fromName ?? m.from,
    m.subject,
    if (count > 1) t.list.messages(n: count),
    if (m.snippet.isNotEmpty) m.snippet,
    if (m.hasAttachments ?? false) t.smistamento.attachments,
    t.list.account(name: a.name),
    _time(context, m),
  ].join(', ');
}

String _time(BuildContext context, Message m) =>
    messageTime(m.date, GetIt.I<Clock>().now(), Localizations.localeOf(context).languageCode, context.t.list.yesterday);
