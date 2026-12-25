import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:get_it/get_it.dart';
import 'package:intl/intl.dart';

import '../../../core/domain/access_code.dart';
import '../../../core/domain/account.dart';
import '../../../core/domain/inbox_repository.dart';
import '../../../core/domain/mailbox.dart';
import '../../../core/domain/message.dart';
import '../../../core/domain/platform_services.dart';
import '../../../core/domain/result.dart';
import '../../../core/domain/trusted_senders_repository.dart';
import '../../../design_system/design_system.dart';
import '../../../i18n/strings.g.dart';
import '../domain/fwfh_html.dart';
import '../domain/link_table.dart';
import '../domain/quoted_text.dart';
import '../domain/reply_kind.dart';
import '../domain/safe_html.dart';
import 'attachment_actions.dart';
import 'attachment_chips.dart';
import 'link_guard.dart';
import 'message_time.dart';
import 'original_view.dart';

/// The thread of an open Conversazione, newest first: each message with its details, its menu (Rispondi,
/// Rispondi a tutti, Inoltra: [onAct]), its body split into body, signature and quote, and its attachments.
/// HTML bodies render cleaned, their remote resources blocked unless shown for the message or its sender is
/// in [trusted] (ADR 0007). State, fetching and shortcuts are the `ConversationView`'s: none here (ADR 0014).
class const ConversationBody({
  super.key,
  required final Account account,

  /// Oldest first, never empty.
  required final List<ConversationMessage> messages,
  required final List<Label> labels,
  required final Set<String> trusted,
  required final Map<String, bool> expanded,

  /// Why a body could not be downloaded, by message id.
  required final Map<String, Failure> failed,
  required final AttachmentActions attachments,

  /// The Codice di accesso of a message (#466), copied by [onCopyCode] from the card above its body;
  /// [deletesCopiedCode]: its message goes with it.
  required final AccessCode? Function(ConversationMessage message) codeOf,
  required final bool deletesCopiedCode,
  required final void Function(String id, AccessCode code) onCopyCode,

  /// [hasBody]: the body and its attachments are known, nothing to download.
  required final void Function(String id, {required bool hasBody}) onToggle,
  required final void Function(String id) onFetchBody,
  required final void Function(ReplyKind kind, String messageId) onAct,

  /// The × of an Etichetta's chip: takes it off the whole Conversazione.
  required final ValueChanged<Label> onRemoveLabel,
}) extends StatefulWidget {
  @override
  State<ConversationBody> createState() => _ConversationBodyState();
}

class _ConversationBodyState() extends State<ConversationBody> {
  final _trust = GetIt.I<TrustedSendersRepository>();

  /// A body is cleaned and split once per message and permission, not on every build.
  final _safe = <(String, bool), SafeHtml>{};
  final _parts = <(String, bool), BodyParts>{};
  final _links = <(String, bool), LinkTable>{};
  final _fallbacks = <(String, bool), FwfhHtml>{};
  final _nonce = newLinkNonce();

  bool _allowRemote(Message message) =>
      widget.trusted.contains(normalizeAddress(message.from)) || _trust.shownOnce(widget.account.id, message.id);

  /// The cleaned HTML of a message, null for plain text.
  SafeHtml? _html(Message message, MessageBody body) {
    if (body.kind == BodyKind.testo) return null;
    final allow = _allowRemote(message);
    return _safe[(message.id, allow)] ??= prepareHtml(body.content, allowRemote: allow);
  }

  /// Body, signature and quote of a message (ThreadView), after the cleaning.
  BodyParts _split(Message message, MessageBody body) {
    final safe = _html(message, body);
    return _parts[(message.id, safe != null && _allowRemote(message))] ??= safe == null
        ? splitText(body.content)
        : splitHtml(safe.html);
  }

  /// One part of a body: HTML on its cartoncino, or text.
  Widget _part(String content, BodyKind kind, Message message, {bool quiet = false}) {
    if (kind == BodyKind.testo) {
      return PostinoMessageBody(text: content, quiet: quiet);
    }
    final allow = _allowRemote(message);
    // Every link is a token: a tap names the link itself, never a URL to compare.
    final table = _links[(content, allow)] ??= tokenizeLinks(content, nonce: _nonce);
    return PostinoHtmlCard(
      html: table.html,
      fallbackHtml: () => _fallbacks[(content, allow)] ??= adaptForFwfh(table.html),
      quiet: quiet,
      // A trusted sender's images are not blocked: a src-less one there is a `cid:` one, labelled by its alt.
      blockedImageLabel: allow ? null : context.t.conversazione.blockedImage,
      allowRemoteImages: allow,
      onTapUrl: (url) => unawaited(openTokenLink(context, table, url)),
    );
  }

  /// Under the header, above the body: its Codice di accesso, and the images blocked (not for a Mittente fidato).
  List<Widget> _notices(Message message, MessageBody? body, Translations$conversazione$it t) => [
    if (widget.codeOf((message: message, body: body)) case final code?)
      PostinoCodeCard(
        key: ValueKey('access-code-${message.id}'),
        title: context.t.codice.title,
        code: code.grouped,
        codeSemanticLabel: code.spelled,
        actionLabel: widget.deletesCopiedCode ? context.t.codice.copyAndDelete : context.t.codice.copyGeneric,
        onCopy: () => widget.onCopyCode(message.id, code),
      ),
    if (body != null && (_html(message, body)?.blocked ?? false))
      PostinoBanner(
        tone: PostinoBannerTone.info,
        icon: PostinoIcons.image,
        title: t.imagesBlocked,
        message: t.imagesBlockedBody,
        spaced: false,
        actionLabel: t.showImages,
        onAction: () => setState(() => _trust.showOnce(widget.account.id, message.id)),
        secondaryActionLabel: t.alwaysFromSender,
        onSecondaryAction: () => unawaited(_trust.trust(message.from)),
      ),
  ];

  @override
  Widget build(BuildContext context) {
    final t = context.t.conversazione;
    final messages = widget.messages;
    final a = widget.account;
    final now = GetIt.I<Clock>().now();
    final accountRef = (color: PostinoAccountColor.values[a.color], initial: a.initial);
    final locale = Localizations.localeOf(context).languageCode;
    String name(String entry) {
      final m = parseMailbox(entry);
      return m.address.toLowerCase() == a.address.toLowerCase() ? t.me : m.name ?? m.address;
    }

    // Oldest first: a signature folds when an earlier message already had it.
    final parts = <String, BodyParts>{
      for (final (:message, :body) in messages)
        if (body != null) message.id: _split(message, body),
    };
    final flags = repeatedSignatures(parts.values.map((p) => p.signatureKey));
    final labels = [
      for (final l in widget.labels)
        if (l.kind == LabelKind.etichetta && messages.any((m) => m.message.labelIds.contains(l.id))) l,
    ];
    final shown = {
      for (final (i, MapEntry(:key, :value)) in parts.entries.indexed) key: foldBody(value, repeated: flags[i]),
    };
    final subject = messages.first.message.subject;
    return PostinoThreadView(
      subject: subject,
      announcement: t.announcement(subject: subject, n: messages.length),
      account: accountRef,
      accountName: a.name,
      importantLabel: messages.any((m) => m.message.labelIds.contains('IMPORTANT')) ? t.important : null,
      labels: [for (final l in labels) l.name],
      onRemoveLabel: (name) => widget.onRemoveLabel(labels.firstWhere((l) => l.name == name)),
      removeLabelName: (name) => context.t.selettoreEtichette.remove(name: name),
      messages: [
        for (final (:message, :body) in messages.reversed)
          PostinoThreadMessage(
            key: ValueKey('message-${message.id}'),
            sender: message.fromName ?? message.from,
            address: message.fromName == null ? null : message.from,
            time: messageTime(message.date, now, locale, context.t.list.yesterday),
            preview: message.snippet,
            recipients: message.cc.isEmpty
                ? t.to(recipients: message.to.map(name).join(', '))
                : t.toCc(recipients: message.to.map(name).join(', '), cc: message.cc.map(name).join(', ')),
            details: [
              PostinoMessageDetail(t.from, formatMailbox((name: message.fromName, address: message.from))),
              PostinoMessageDetail(t.toLabel, message.to.join(', ')),
              if (message.cc.isNotEmpty) PostinoMessageDetail(t.cc, message.cc.join(', ')),
              PostinoMessageDetail(t.date, DateFormat.yMMMMEEEEd(locale).add_Hm().format(message.date.toLocal())),
              PostinoMessageDetail(t.receivedOn, a.address, account: accountRef),
            ],
            notices: _notices(message, body, t),
            actions: PostinoMenu(
              buttonKey: ValueKey('message-actions-${message.id}'),
              label: t.messageActions,
              items: [
                for (final (kind, label) in [
                  (ReplyKind.reply, t.reply),
                  (ReplyKind.replyAll, t.replyAll),
                  (ReplyKind.forward, t.forward),
                ])
                  PostinoMenuItem(
                    key: ValueKey('message-${kind.name}-${message.id}'),
                    label: label,
                    onPressed: () => widget.onAct(kind, message.id),
                  ),
                if (originalAvailable && body != null && body.kind == BodyKind.html)
                  PostinoMenuItem(
                    key: ValueKey('message-original-${message.id}'),
                    label: t.viewOriginal,
                    onPressed: () => unawaited(
                      Navigator.of(context).push(
                        PageRouteBuilder<void>(
                          pageBuilder: (_, _, _) => OriginalView(
                            html: body.content,
                            allowRemote: _allowRemote(message),
                            subject: message.subject,
                          ),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
            unread: !message.isRead,
            unreadLabel: context.t.list.unread,
            expanded: widget.expanded[message.id]!,
            // A body without its attachments known (stored before v9) is downloaded again too.
            onToggle: () => widget.onToggle(message.id, hasBody: body != null && body.attachments != null),
            quoteLabel: t.showQuoted,
            attachments: attachmentChips(widget.attachments, message, body, t, locale),
            signature: switch ((body, shown[message.id]?.signature)) {
              (final b?, final s?) => _part(s, b.kind, message, quiet: true),
              _ => null,
            },
            quote: switch ((body, shown[message.id]?.folded)) {
              (final b?, final q?) => _part(q, b.kind, message, quiet: true),
              _ => null,
            },
            // «Caricamento…», offline or failed, and the body fade one into the next (#283).
            body: PostinoFadeSwitcher(
              child: switch ((body, widget.failed[message.id])) {
                (final b?, _) => KeyedSubtree(
                  key: const ValueKey('body'),
                  child: _part(shown[message.id]!.body, b.kind, message),
                ),
                (null, final f?) => PostinoMessageBody.missing(
                  key: const ValueKey('body-missing'),
                  note: f is OfflineFailure ? t.offline : t.failed,
                  actionLabel: t.retry,
                  onAction: () => widget.onFetchBody(message.id),
                ),
                (null, null) => PostinoMessageBody.missing(key: const ValueKey('body-loading'), note: t.loading),
              },
            ),
          ),
      ],
    );
  }
}
