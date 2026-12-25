import 'package:http/http.dart' as http;

import '../../domain/message.dart';
import '../../domain/platform_services.dart';
import '../../domain/result.dart';
import '../../domain/rules/mail_rule.dart';
import '../../domain/rules/rule_content.dart';
import '../../domain/rules/rules_backend.dart';
import '../json_objects.dart';
import '../oauth/oauth_failed.dart';
import '../oauth/oauth_guard.dart';
import 'gmail_filter_codec.dart';
import 'gmail_http.dart';
import 'google_client.dart';

/// The Regole of a Gmail Account: its filters (`users.settings.filters`). The list reads with the mail scope; a write
/// needs `gmail.settings.filters`, and without it is a [RulesScopeFailure].
class GmailRules(
  String accountId,
  SecureStore keychain,
  http.Client httpClient,
  Clock clock, {
  GoogleClient client = const GoogleClient.fromEnvironment(),
  Future<void> Function(Duration) sleep = Future<void>.delayed,
  Duration stall = const Duration(seconds: 30),
}) implements RulesBackend {
  this
    : _gmail = GmailHttp(
        accountId,
        keychain,
        httpClient,
        clock,
        client: client,
        sleep: sleep,
        stall: stall,
        scopeMissing: const RulesScopeFailure(),
      );

  final GmailHttp _gmail;

  static const _filters = 'settings/filters';

  /// The most ids `messages.list` gives, and `messages.batchModify` takes, at once.
  static const _listed = 500;
  static const _modified = 1000;

  @override
  bool get writesAskPermission => true;

  @override
  RuleContent kept(RuleContent content) => content;

  @override
  Future<Result<List<MailRule>>> list() => oauthGuard(
    () async => Ok([for (final f in jsonObjects((await _gmail.get(_filters))['filter'])) ruleOfFilter(f)]),
  );

  @override
  Future<Result<MailRule>> create(RuleContent content) => oauthGuard(() async {
    final created = await _gmail.send('POST', _filters, body: filterOf(content));
    return Ok(MailRule.of(created['id'] as String, content));
  });

  @override
  Future<Result<void>> delete(String id) => oauthGuard(() async {
    try {
      await _gmail.send('DELETE', '$_filters/$id');
    } on OAuthFailed catch (e) {
      if (e.failure is! NotFoundFailure) rethrow;
    }
    return const Ok(null);
  });

  @override
  Future<Result<List<String>>> matching(RuleContent content) => oauthGuard(() async => Ok(await _matching(content)));

  Future<List<String>> _matching(RuleContent content) async {
    final ids = <String>[];
    String? page;
    do {
      final r = await _gmail.get(
        'messages',
        query: {'labelIds': inboxLabelId, 'q': filterQuery(content), 'maxResults': '$_listed', 'pageToken': ?page},
      );
      ids.addAll([for (final m in jsonObjects(r['messages'])) m['id'] as String]);
      page = r['nextPageToken'] as String?;
    } while (page != null);
    return ids;
  }

  @override
  Future<Result<void>> apply(RuleContent content, List<String> messageIds) => oauthGuard(() async {
    // Moved out of the inbox since the user confirmed: left as it is.
    final here = (await _matching(content)).toSet();
    final ids = messageIds.where(here.contains).toList();
    for (var i = 0; i < ids.length; i += _modified) {
      await _gmail.send(
        'POST',
        'messages/batchModify',
        body: {'ids': ids.skip(i).take(_modified).toList(), ...labelChangesOf(content)},
      );
    }
    return const Ok(null);
  });
}
