import 'dart:math' show max, min;

import 'package:http/http.dart' as http;

import '../../domain/platform_services.dart';
import '../../domain/result.dart';
import '../../domain/rules/mail_rule.dart';
import '../../domain/rules/rule_content.dart';
import '../../domain/rules/rules_in_place.dart';
import '../oauth/oauth_failed.dart';
import '../oauth/oauth_guard.dart';
import 'graph_folders.dart';
import 'graph_http.dart';
import 'graph_lookup.dart';
import 'graph_moves.dart';
import 'graph_rule_codec.dart';
import 'graph_rule_mail.dart';
import 'graph_rule_stars.dart';
import 'microsoft_client.dart';

/// The Regole of a Microsoft Account: the rules of its posta in arrivo (`messageRules`). Every call on them, the list
/// too, needs `MailboxSettings.ReadWrite`: without it, a [RulesScopeFailure].
class GraphRules(
  String accountId,
  SecureStore keychain,
  http.Client httpClient,
  Clock clock, {
  MicrosoftClient client = const MicrosoftClient.fromEnvironment(),
  Future<void> Function(Duration) sleep = Future<void>.delayed,
}) implements RulesInPlace {
  this
    : _graph = GraphHttp(
        accountId,
        keychain,
        httpClient,
        clock,
        client: client,
        sleep: sleep,
        forbidden: const RulesScopeFailure(),
      );

  final GraphHttp _graph;
  late final _folders = GraphFolders(_graph);
  late final _mail = GraphRuleMail(_graph, GraphMoves(_graph, _folders, GraphLookup(_graph)));

  static const _rules = 'mailFolders/inbox/messageRules';

  /// How the names of the rules Postino writes begin: an edit renames only those.
  static const _prefix = 'Postino: ';

  @override
  bool get writesAskPermission => false;

  @override
  RuleContent kept(RuleContent content) => GraphRuleCodec.kept(content);

  @override
  Future<Result<List<MailRule>>> list() => oauthGuard(() async {
    // First, so that without the permission nothing else is asked.
    final rules = await _inOrder();
    final codec = await _codec();
    return Ok([for (final r in rules) codec.decode(r)]);
  });

  @override
  Future<Result<MailRule>> create(RuleContent content) => oauthGuard(() async {
    final rules = await _inOrder();
    final last = rules.fold(0, (n, r) => max(n, r['sequence'] as int? ?? 0));
    final codec = await _codec(archiving: content.archive);
    // Outlook accepts a double, as after a creation whose answer got lost: the one there is enough.
    final same = rules.map(codec.decode).where((r) => r.editable && r.content == content).firstOrNull;
    if (same != null) return Ok(same);
    if (content.star) await _nameCategory();
    final created = await _graph.send(
      'POST',
      _rules,
      body: {
        'displayName': _name(content),
        'sequence': last + 1,
        'isEnabled': true,
        'conditions': codec.conditionsOf(content),
        'actions': codec.actionsOf(content),
      },
    );
    return Ok(codec.decode(created));
  });

  @override
  Future<Result<MailRule>> update(String id, RuleContent content) => oauthGuard(() async {
    final now = await _graph.get('$_rules/$id');
    final codec = await _codec(archiving: content.archive);
    final rule = codec.decode(now);
    if (!rule.editable) throw const OAuthFailed(NotFoundFailure());
    if (content.star) await _nameCategory();
    final changed = await _graph.send(
      'PATCH',
      '$_rules/$id',
      body: {
        if ('${now['displayName']}'.startsWith(_prefix)) 'displayName': _name(content),
        'conditions': codec.conditionsOf(content, clear: true),
        'actions': {...codec.actionsOf(content, clear: true), 'stopProcessingRules': rule.stops},
      },
    );
    return Ok(codec.decode(changed));
  });

  @override
  Future<Result<void>> delete(String id) => oauthGuard(() async {
    try {
      // Changed elsewhere, it may say more than what the user saw and chose to delete.
      if (!(await _codec()).decode(await _graph.get('$_rules/$id')).editable) return const Err(NotFoundFailure());
      await _graph.send('DELETE', '$_rules/$id');
    } on OAuthFailed catch (e) {
      if (e.failure is! NotFoundFailure) rethrow;
    }
    return const Ok(null);
  });

  @override
  Future<Result<List<String>>> matching(RuleContent content) =>
      oauthGuard(() async => Ok(await _mail.matching(kept(content))));

  @override
  Future<Result<void>> apply(RuleContent content, List<String> messageIds) => oauthGuard(() async {
    await _mail.apply(kept(content), messageIds);
    return const Ok(null);
  });

  /// The rules as Outlook has them, in the order it applies them.
  Future<List<Map<String, dynamic>>> _inOrder() async =>
      (await _graph.list(_rules))..sort((a, b) => (a['sequence'] as int? ?? 0).compareTo(b['sequence'] as int? ?? 0));

  /// With [archiving] the folder Archivio is created when the mailbox has none, as the Azione does.
  Future<GraphRuleCodec> _codec({bool archiving = false}) async {
    var archive = await _folders.idOf(GraphMoves.archive);
    if (archive == null && archiving) archive = (await _folders.create(GraphMoves.archiveName)).id;
    return GraphRuleCodec(archiveId: archive, systemLabels: await _folders.systemLabels());
  }

  /// The category of the Stella among those of the user, which is where Outlook looks for them. One already there is
  /// refused, and that is fine: the rule itself says whether it can be used.
  Future<void> _nameCategory() async {
    try {
      await _graph.send(
        'POST',
        'outlook/masterCategories',
        // Yellow, as the Stella.
        body: {'displayName': GraphRuleStars.category, 'color': 'preset3'},
      );
    } on OAuthFailed catch (e) {
      if (e.failure is! UnexpectedFailure && e.failure is! RejectedFailure) rethrow;
    }
  }

  static String _name(RuleContent c) {
    final what = [c.from, c.to, c.subject].where((s) => s.isNotEmpty).join(' · ');
    final name = '$_prefix${what.isEmpty ? '📎' : what}';
    return name.substring(0, min(name.length, 200));
  }
}
