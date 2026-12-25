import '../../domain/mailbox.dart';
import '../../domain/message.dart';
import '../../domain/result.dart';
import '../../domain/rules/rule_content.dart';
import '../oauth/oauth_failed.dart';
import 'graph_http.dart';
import 'graph_message_parser.dart';
import 'graph_moves.dart';

/// A Regola on the mail already in the posta in arrivo of a Microsoft Account: Outlook's rules reach only the new one.
class GraphRuleMail(final GraphHttp _graph, final GraphMoves _moves) {
  static const _inbox = 'mailFolders/inbox/messages';

  /// The ids of the messages of the posta in arrivo that [content] matches now. The recipients and the subject are
  /// compared here: Graph has no `$filter` on the recipients.
  // ponytail: reads the headers of the whole posta in arrivo when no address of the sender narrows it.
  Future<List<String>> matching(RuleContent content) async {
    final sender = content.from.isEmpty || content.from.startsWith('@')
        ? null
        : "from/emailAddress/address eq '${content.from.replaceAll("'", "''")}'";
    final messages = await _graph.list(
      _inbox,
      query: {
        r'$select': 'id,conversationId,from,toRecipients,ccRecipients,subject,receivedDateTime,hasAttachments',
        r'$filter': ?sender,
      },
    );
    return [
      for (final j in messages)
        if (_matches(content, parseGraphMessage(j, labelId: inboxLabelId))) j['id'] as String,
    ];
  }

  static bool _matches(RuleContent c, Message m) {
    final to = [...m.to, ...m.cc].map((r) => parseMailbox(r).address);
    return (c.from.isEmpty || _says(c.from, m.from)) &&
        (c.to.isEmpty || to.any((a) => _says(c.to, a))) &&
        m.subject.toLowerCase().contains(c.subject.toLowerCase()) &&
        (!c.hasAttachment || m.hasAttachments == true);
  }

  /// Whether [wanted], an address or a domain with its «@», is that of [address].
  static bool _says(String wanted, String address) => wanted.startsWith('@')
      ? address.toLowerCase().endsWith(wanted.toLowerCase())
      : address.toLowerCase() == wanted.toLowerCase();

  /// Applies the Azioni of [content] to those of [ids] that still match. The Stella goes on at once: only a rule needs
  /// the category.
  Future<void> apply(RuleContent content, List<String> ids) async {
    // Moved out of the inbox since the user confirmed: left as it is.
    final here = (await matching(content)).toSet();
    await Future.wait(ids.where(here.contains).map((id) => _apply(content, id)));
  }

  Future<void> _apply(RuleContent content, String id) async {
    try {
      if (content.star || content.markRead) {
        await _graph.send(
          'PATCH',
          'messages/$id',
          body: {
            if (content.star) 'flag': {'flagStatus': 'flagged'},
            if (content.markRead) 'isRead': true,
          },
        );
      }
      final to = content.delete ? GraphMoves.trash : content.labelId ?? (content.archive ? GraphMoves.archive : null);
      if (to != null) await _moves.move(id, to);
    } on OAuthFailed catch (e) {
      // Gone since it was found.
      if (e.failure is! NotFoundFailure) rethrow;
    }
  }
}
