import 'package:enough_mail/enough_mail.dart' show MailAddress, MediaType, MessageBuilder;
import 'package:get_it/get_it.dart';

import '../domain/device_attachments.dart';

import '../domain/html_text.dart';
import '../domain/mailbox.dart';
import '../domain/message.dart';
import '../domain/result.dart';

/// The raw RFC 5322 text of [m], dated [date]: multipart/alternative, the plain text read off the HTML,
/// with In-Reply-To and References of a reply; inside a multipart/mixed with [attachments] (the bytes of
/// [OutgoingMessage.attachments], in order) when it carries any (a forward #37, files from the device #416).
/// Rendered once: the same text goes to the Bozza and to the send.
String renderMime(OutgoingMessage m, DateTime date, [List<AttachmentBytes> attachments = const []]) {
  MailAddress address(String s) {
    final p = parseMailbox(s);
    return MailAddress(p.name, p.address);
  }

  final text = htmlText(m.body);
  final MessageBuilder builder;
  if (m.attachments.isEmpty) {
    builder = MessageBuilder.prepareMultipartAlternativeMessage(plainText: text, htmlText: m.body);
  } else {
    builder = MessageBuilder.prepareMultipartMixedMessage()..addMultipartAlternative(plainText: text, htmlText: m.body);
    for (final (i, f) in m.attachments.indexed) {
      final a = f.attachment;
      builder.addBinary(
        attachments[i],
        MediaType.fromText(a.mimeType ?? 'application/octet-stream'),
        filename: a.name.isEmpty ? null : a.name,
      );
    }
  }
  builder
    ..from = [address(m.from)]
    ..to = m.to.map(address).toList()
    ..cc = m.cc.map(address).toList()
    ..bcc = m.bcc.map(address).toList()
    ..subject = m.subject
    ..messageId = m.messageId
    ..date = date;
  if (m.inReplyTo case final id?) builder.setHeader('In-Reply-To', id);
  if (m.references.isNotEmpty) {
    builder.setHeader('References', m.references.join(' '));
  }
  return builder.buildMimeMessage().renderMessage();
}

/// [renderMime] after downloading the forwarded attachments of [m] through [fetch] and reading the files from the
/// device off the disk ([DeviceAttachments], offline too); the first failure is the [Err].
// ponytail: every Bozza save renders the files again and uploads them all to the Provider (Gmail `drafts`, Graph
// `messages`), as for a forward: fine for v1; upload only what changed (or skip the attachments in the Bozza) if
// large Bozze make saving slow.
Future<Result<String>> renderMimeFetching(
  OutgoingMessage m,
  DateTime date,
  Future<Result<AttachmentBytes>> Function(String messageId, String attachmentId) fetch,
) async {
  final bytes = <AttachmentBytes>[];
  for (final f in m.attachments) {
    final read = switch (f.sourceMessageId) {
      final source? => fetch(source, f.attachment.id),
      null => GetIt.I<DeviceAttachments>().bytes(f.attachment.id),
    };
    switch (await read) {
      case Ok(:final value):
        bytes.add(value);
      case Err(:final failure):
        return Err(failure);
    }
  }
  return Ok(renderMime(m, date, bytes));
}
