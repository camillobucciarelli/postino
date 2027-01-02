import 'dart:math';
import 'dart:typed_data';

import '../../domain/result.dart';
import '../../domain/rules/mail_rule.dart';
import '../../domain/rules/rule_content.dart';
import '../../domain/rules/rule_trait.dart';
import '../../domain/rules/rules_by_script.dart';
import '../../domain/rules/rules_status.dart';
import '../imap/imap_failure.dart';
import 'managesieve_client.dart';
import 'sieve_connection.dart';
import 'sieve_include.dart';
import 'sieve_rule_codec.dart';
import 'sieve_rule_folders.dart';
import 'sieve_rule_mail.dart';
import 'sieve_script.dart';

/// What the server holds now: the Regole of Postino's script (none when it is not there, null when Postino cannot read
/// it), the active script, and its text when it is someone else's.
typedef _Scripts = ({List<SieveRule>? rules, String? active, Uint8List? foreign});

/// The Regole of an IMAP Account whose server runs Sieve: all in one script, [SieveInclude.script], reached through
/// ManageSieve. The scripts are read again before every write: the protocol has no conditional one.
class SieveRules(final SieveConnection _connection) implements RulesByScript {
  /// The id of the one row that stands for the rules made elsewhere.
  static const foreignId = 'sieve:altrove';

  @override
  bool get writesAskPermission => false;

  @override
  RuleContent kept(RuleContent content) => SieveRuleCodec.kept(content);

  @override
  Future<Result<({List<MailRule> rules, RulesStatus status})>> read() => _connection.sieve((c) async {
    final extensions = c.capabilities.extensions;
    final now = await _read(c);
    return (
      rules: _listOf(now),
      status: RulesStatus(
        link: _linkOf(now, extensions),
        obstacle: _linkOf(now, extensions) == RulesLink.blocked ? _obstacleOf(now, extensions) : null,
        foreign: now.foreign != null,
        unsupported: {
          for (final MapEntry(key: trait, value: needed) in SieveRuleCodec.extensionsByTrait.entries)
            if (!extensions.containsAll(needed)) trait,
        },
      ),
    );
  });

  @override
  Future<Result<List<MailRule>>> list() => _connection.sieve((c) async => _listOf(await _read(c)));

  static List<MailRule> _listOf(_Scripts now) {
    final foreign = now.foreign;
    return [
      for (final r in now.rules ?? const <SieveRule>[]) MailRule.of(r.id, r.content),
      if (now.rules == null || foreign != null && SieveInclude.hasOthers(foreign))
        const MailRule(
          id: foreignId,
          conditions: [RuleTrait(RuleTraitKind.otherCondition)],
          actions: [RuleTrait(RuleTraitKind.otherAction)],
          editable: false,
        ),
    ];
  }

  @override
  Future<Result<MailRule>> create(RuleContent content) => _connection.sieve((c) async {
    final wanted = kept(content);
    _checkSupported(c, wanted);
    // Before the folder, which may have to be created: a refusal leaves the mailbox as it was.
    _checkLinked(c, await _read(c));
    final folder = await _folderFor(wanted);
    final now = await _read(c);
    final rules = _checkLinked(c, now);
    // A double, as after a creation whose answer got lost: the one there is enough.
    final same = rules.where((r) => r.content == wanted).firstOrNull;
    if (same != null) return MailRule.of(same.id, same.content);
    // On before there is a Regola in it: one that the user saw fail, and gave up, never starts later with the next one.
    if (now.active == null) {
      await _write(c, rules);
      await c.setActive(SieveInclude.script);
    }
    final id = _newId();
    await _write(c, [...rules, (id: id, content: wanted, folder: folder)]);
    return MailRule.of(id, wanted);
  });

  @override
  Future<Result<MailRule>> update(String id, RuleContent content) => _connection.sieve((c) async {
    final wanted = kept(content);
    _checkSupported(c, wanted);
    final folder = await _folderFor(wanted);
    final rules = (await _read(c)).rules;
    if (rules == null || !rules.any((r) => r.id == id)) throw const ImapFailed(NotFoundFailure());
    await _write(c, [for (final r in rules) r.id == id ? (id: id, content: wanted, folder: folder) : r]);
    return MailRule.of(id, wanted);
  });

  @override
  Future<Result<void>> delete(String id) => _connection.sieve((c) async {
    final rules = (await _read(c)).rules;
    // Changed elsewhere, the script may say more than what the user saw and chose to delete.
    if (rules == null) throw const ImapFailed(NotFoundFailure());
    if (rules.any((r) => r.id == id)) {
      await _write(c, rules.where((r) => r.id != id).toList());
    }
  });

  @override
  Future<Result<void>> activate({required bool foreign}) => _connection.sieve((c) async {
    final now = await _read(c);
    switch (_linkOf(now, c.capabilities.extensions)) {
      case RulesLink.on:
        return;
      case RulesLink.blocked || RulesLink.unreadable:
        throw const ImapFailed(RejectedFailure('the scripts on the server cannot run the Regole of Postino'));
      case RulesLink.confirm || RulesLink.off:
        final theirs = now.foreign;
        if (theirs == null) return c.setActive(SieveInclude.script);
        if (!foreign) throw const ImapFailed(RulesConfirmFailure(foreign: true));
        final changed = SieveInclude.addTo(theirs)!;
        await c.checkScript(changed);
        await c.putScript(now.active!, changed);
    }
  });

  @override
  Future<Result<List<String>>> matching(RuleContent content) => imapGuard(
    () =>
        _connection.imap((c, session) => SieveRuleMail(session, SieveRuleFolders(session)).matching(c, kept(content))),
  );

  @override
  Future<Result<void>> apply(RuleContent content, List<String> messageIds) => imapGuard(
    () => _connection.imap(
      (c, session) => SieveRuleMail(session, SieveRuleFolders(session)).apply(c, kept(content), messageIds),
    ),
  );

  static RulesLink _linkOf(_Scripts now, Set<String> extensions) {
    final _Scripts(:rules, :active, :foreign) = now;
    if (rules == null) return RulesLink.unreadable;
    if (active == SieveInclude.script || foreign != null && SieveInclude.isIn(foreign)) return RulesLink.on;
    if (_obstacleOf(now, extensions) != null) return RulesLink.blocked;
    if (rules.isNotEmpty) return RulesLink.off;
    return foreign == null ? RulesLink.on : RulesLink.confirm;
  }

  /// What keeps the script of someone else, if one is active, from getting the call.
  static RulesObstacle? _obstacleOf(_Scripts now, Set<String> extensions) => switch (now.foreign) {
    null => null,
    _ when !extensions.contains('include') => RulesObstacle.noInclude,
    final theirs => SieveInclude.addTo(theirs) == null ? RulesObstacle.unreadableScript : null,
  };

  /// The Regole there, when the server runs them or will do at the first one; else why a new one cannot be added now.
  static List<SieveRule> _checkLinked(ManageSieveClient c, _Scripts now) =>
      switch (_linkOf(now, c.capabilities.extensions)) {
        RulesLink.on => now.rules!,
        RulesLink.confirm || RulesLink.off => throw ImapFailed(RulesConfirmFailure(foreign: now.foreign != null)),
        RulesLink.blocked => throw const ImapFailed(RejectedFailure('another script runs, and cannot call this one')),
        RulesLink.unreadable => throw const ImapFailed(RejectedFailure('the script of Postino was changed elsewhere')),
      };

  static void _checkSupported(ManageSieveClient c, RuleContent content) {
    final missing = SieveRuleCodec.extensionsOf(content).difference(c.capabilities.extensions);
    if (missing.isNotEmpty) throw ImapFailed(RejectedFailure('the server has no ${missing.join(', ')}'));
    if (content.conditions.isEmpty || content.actions.isEmpty) {
      throw const ImapFailed(RejectedFailure('a Regola needs a condition and an Azione'));
    }
  }

  static Future<_Scripts> _read(ManageSieveClient c) async {
    final scripts = await c.listScripts();
    final active = scripts.where((s) => s.active).firstOrNull?.name;
    return (
      rules: scripts.any((s) => s.name == SieveInclude.script)
          ? SieveScript.decode(await c.getScript(SieveInclude.script))
          : const <SieveRule>[],
      active: active,
      foreign: active == null || active == SieveInclude.script ? null : await c.getScript(active),
    );
  }

  static Future<void> _write(ManageSieveClient c, List<SieveRule> rules) => c.putScript(
    SieveInclude.script,
    SieveScript.encode(rules) ?? (throw const ImapFailed(RejectedFailure('a text of the Regola cannot be written'))),
  );

  static String _newId() {
    final random = Random.secure();
    return [for (var i = 0; i < 16; i++) random.nextInt(16).toRadixString(16)].join();
  }

  Future<String?> _folderFor(RuleContent content) async =>
      content.labelId == null && !content.archive && !content.delete
      ? null
      : await _connection.imap((c, session) => SieveRuleFolders(session).pathFor(c, content));
}
