import 'package:enough_mail/enough_mail.dart'
    show BodyPart, ContentDisposition, ImapClient, MediaSubtype, MessageSequence, MimeMessage;

import '../../domain/mail_action.dart';
import '../../domain/mailbox.dart';
import '../../domain/message.dart';
import '../../domain/rules/rule_content.dart';
import '../../domain/rules/rule_match.dart';
import '../imap/imap_actions.dart';
import '../imap/imap_body_structure.dart';
import '../imap/imap_folder_sync.dart' show search;
import '../imap/imap_folders.dart';
import '../imap/imap_lookup.dart';
import '../imap/imap_message_parser.dart';
import '../imap/imap_purge.dart';
import '../imap/imap_session.dart';
import 'sieve_rule_folders.dart';

/// A Regola on the mail already in the posta in arrivo of an IMAP Account: Sieve runs only on the new one.
class SieveRuleMail(final ImapSession _session, final SieveRuleFolders _folders) {
  /// Messages per FETCH: a few headers each.
  static const _page = 200;

  /// An address a quoted SEARCH string carries as it is.
  static final _quotable = RegExp(r'^[\x21\x23-\x5b\x5d-\x7e]+@[\x21\x23-\x5b\x5d-\x7e]+$');

  /// The ids of the messages of the posta in arrivo that [content] matches now, read as its script does.
  // ponytail: reads four headers of every message of the posta in arrivo when no address of the sender narrows it.
  Future<List<String>> matching(ImapClient c, RuleContent content) async =>
      _matching(c, content, (await _folders.list(c)).firstWhere((f) => f.role == FolderRole.inbox));

  Future<List<String>> _matching(ImapClient c, RuleContent content, ImapFolder inbox) async {
    final box = await selectFolder(c, inbox.path);
    String idOf(int uid) => imapMessageId(inbox.path, box.uidValidity ?? 0, uid);
    final sender = _quotable.hasMatch(content.from) ? 'FROM "${content.from}"' : 'ALL';
    final headers = content.copyWith(hasAttachment: false);
    final found = <int>[];
    await _fetch(c, await search(c, sender), 'BODY.PEEK[HEADER.FIELDS (FROM TO CC SUBJECT)]', (uid, m) {
      if (headers.conditions.isEmpty || _matches(headers, m)) found.add(uid);
    });
    if (!content.hasAttachment) return [for (final uid in found) idOf(uid)];
    final attached = <int>[];
    await _fetch(c, found, 'BODYSTRUCTURE', (uid, m) {
      if (m.body case final body? when _hasAttachment(body)) attached.add(uid);
    });
    return [for (final uid in attached) idOf(uid)];
  }

  /// Any of several senders will do, as for the `address` test.
  static bool _matches(RuleContent headers, MimeMessage m) {
    List<String> addresses(String name) => headerAddresses(m.getHeaderValue(name) ?? '');
    final message = parseImapMessage(m, id: '', labelId: inboxLabelId).message;
    final from = addresses('from');
    return (from.isEmpty ? [''] : from).any(
      (sender) => ruleMatches(
        headers,
        Message(
          id: message.id,
          messageId: message.messageId,
          conversationId: message.conversationId,
          labelIds: message.labelIds,
          isRead: message.isRead,
          isStarred: message.isStarred,
          from: sender,
          to: addresses('to'),
          cc: addresses('cc'),
          subject: message.subject,
          snippet: message.snippet,
          date: message.date,
        ),
        wholeWords: false,
        asciiCase: true,
      ),
    );
  }

  /// Whether [root] has an attachment for the app, or one of the two more that the script counts
  /// (`SieveRuleCodec`): the number the user confirms is what the Regola would do.
  static bool _hasAttachment(BodyPart root) {
    final parts = [root, ..._messagesIn(root)].expand(structureParts).toList();
    return imapAttachments(parts).isNotEmpty || parts.any((p) => p.disposition == ContentDisposition.attachment);
  }

  /// The messages forwarded inside [part], at any depth.
  static Iterable<BodyPart> _messagesIn(BodyPart part) sync* {
    for (final p in part.parts ?? const <BodyPart>[]) {
      if (part.contentType?.mediaType.sub == MediaSubtype.messageRfc822) yield p;
      yield* _messagesIn(p);
    }
  }

  Future<void> _fetch(ImapClient c, List<int> uids, String what, void Function(int uid, MimeMessage m) read) async {
    for (var i = 0; i < uids.length; i += _page) {
      final r = await c.uidFetchMessages(
        MessageSequence.fromIds(uids.skip(i).take(_page).toList(), isUid: true),
        '(UID $what)',
        responseTimeout: ImapSession.timeout,
      );
      for (final m in r.messages) {
        if (m.uid case final uid?) read(uid, m);
      }
    }
  }

  /// Applies the Azioni of [content] to those of [ids] that still match.
  Future<void> apply(ImapClient c, RuleContent content, List<String> ids) async {
    final folders = await _folders.list(c);
    // Moved out of the inbox since the user confirmed: left as it is.
    final here = (await _matching(c, content, folders.firstWhere((f) => f.role == FolderRole.inbox))).toSet();
    Future<String?> unknown(String _) async => null;
    final actions = ImapActions(
      _session,
      ImapLookup(_session),
      _folders.moves,
      ImapPurge(_session, unknown),
      (_) async => folders,
      unknown,
    );
    for (final id in ids.where(here.contains)) {
      // The flags before the move, which gives the message another id. One gone meanwhile is left alone.
      for (final action in [
        if (content.star) const Star(),
        if (content.markRead) const MarkRead(),
        if (content.labelId case final label?) ApplyLabel(label),
        if (content.archive) const Archive(),
        if (content.delete) const Delete(),
      ]) {
        await actions.apply(c, id, action, null, null);
      }
    }
  }
}
