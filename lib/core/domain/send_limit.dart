import 'dart:convert';

import 'account.dart';

/// The biggest message Gmail sends: 35 MB of RFC 5322 text (`messages.send`).
const gmailSendLimitBytes = 36700160;

/// The biggest message Postino sends through Microsoft Graph in v1: 3 MB of RFC 5322 text, the size under which
/// `sendMail` takes the whole MIME in one request (`invio-posta-per-provider.md` §2: attachments up to 3 MB go in
/// one POST, larger ones need an upload session).
// ponytail: the ceiling of the simple path, not Graph's (150 MB per attachment with an upload session): bigger
// attachments come with #203 (upload session), once the real `sendMail` MIME limit and the Message-ID through
// that path are measured on an Outlook.com Account. Measured on the whole text, base64 included: under ~2.2 MB of files.
const microsoftSendLimitBytes = 3 * 1024 * 1024;

/// The biggest message Postino sends through IMAP/SMTP: 25 MB of RFC 5322 text, a local ceiling so a huge attachment
/// is not read into memory nor base64-encoded at every replay of the Bozza (#418). The server's `SIZE` still applies.
const imapSendLimitBytes = 25 * 1024 * 1024;

/// The biggest message iCloud sends: 20 MB, incoming and outgoing (https://support.apple.com/en-us/102198, «Mailbox
/// size and message sending limits in iCloud»); up to 5 GB only with Mail Drop, which Postino does not use. Apple does
/// not say which megabyte, so decimal ones: under the limit either way.
const icloudSendLimitBytes = 20 * 1000 * 1000;

/// The biggest message [provider] accepts, null when only the server knows (none now): the server declares it
/// (`SIZE`) when the message is submitted. The one place where the limit is chosen per Provider.
int? sendLimitBytes(ProviderKind provider) => switch (provider) {
  ProviderKind.gmail => gmailSendLimitBytes,
  ProviderKind.microsoft => microsoftSendLimitBytes,
  ProviderKind.imap => imapSendLimitBytes,
  ProviderKind.icloud => icloudSendLimitBytes,
};

/// What [estimatedMimeBytes] adds for the headers and the MIME parts' own headers and boundaries.
// ponytail: fixed, not per part: a few hundred bytes each, so dozens of tiny files could eat it; count the parts if so.
const mimeOverheadBytes = 4 * 1024;

/// The size of the RFC 5322 text guessed before rendering it (#416): [attachmentBytes] and the HTML [body] counted
/// twice (the HTML part and its plain text alternative), each in base64 with a CRLF every 76 characters, plus
/// [mimeOverheadBytes]. Never under the rendered text; the real check stays the outbox's, on that text.
int estimatedMimeBytes(int attachmentBytes, String body) =>
    _base64Lines(attachmentBytes) + 2 * _base64Lines(utf8.encode(body).length) + mimeOverheadBytes;

int _base64Lines(int bytes) {
  final chars = (bytes + 2) ~/ 3 * 4;
  return chars + (chars + 75) ~/ 76 * 2;
}
