import 'dart:io' show X509Certificate;
import 'dart:math';
import 'dart:typed_data';

import 'package:enough_mail/enough_mail.dart' show ImapClient;

import '../../domain/platform_services.dart';
import '../../domain/result.dart';
import '../../domain/rules/mail_rule.dart';
import '../../domain/rules/rule_content.dart';
import '../../domain/rules/rule_trait.dart';
import '../../domain/rules/rules_by_script.dart';
import '../../domain/rules/rules_status.dart';
import '../imap/imap_failure.dart';
import '../imap/imap_session.dart';
import '../imap/password_credentials.dart';
import 'managesieve_client.dart';
import 'managesieve_exception.dart';
import 'managesieve_wire.dart';
import 'sieve_include.dart';
import 'sieve_rule_codec.dart';
import 'sieve_rule_folders.dart';
import 'sieve_rule_mail.dart';
import 'sieve_script.dart';

/// What the server holds now: the Regole of Postino's script (none when it is not there, null when Postino cannot read
/// it), the active script, and its text when it is someone else's.
typedef _Scripts = ({List<SieveRule>? rules, String? active, Uint8List? foreign});

/// The Regole of an IMAP Account whose server runs Sieve: all in one script, [SieveInclude.script], reached through
/// ManageSieve with the credentials of the mail. Each call opens its own connections and closes them. The scripts are
/// read again before every write: the protocol has no conditional one.
class SieveRules(
  final String _accountId,

  /// The user name: the Account's address.
  final String _address,
  final SecureStore _keychain, {

  /// Where the service is, when the user gave it by hand; else the IMAP server, on the standard port.
  final ({String host, int port})? _server,
  final ImapConnector _connect = connectImap,
  final bool Function(X509Certificate)? _onBadCertificate,
  final SieveUpgrade? _upgrade,
  final Duration _timeout = const Duration(seconds: 15),
}) implements RulesByScript {
  /// The id of the one row that stands for the rules made elsewhere.
  static const foreignId = 'sieve:altrove';

  @override
  bool get writesAskPermission => false;

  @override
  RuleContent kept(RuleContent content) => SieveRuleCodec.kept(content);

  @override
  Future<Result<RulesStatus>> status() => _run((c) async {
    final extensions = c.capabilities.extensions;
    return RulesStatus(
      link: _linkOf(await _read(c), extensions),
      unsupported: {
        for (final MapEntry(key: trait, value: needed) in SieveRuleCodec.extensionsByTrait.entries)
          if (!extensions.containsAll(needed)) trait,
      },
    );
  });

  @override
  Future<Result<List<MailRule>>> list() => _run((c) async {
    final now = await _read(c);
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
  });

  @override
  Future<Result<MailRule>> create(RuleContent content) => _run((c) async {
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
    final id = _newId();
    await _write(c, [...rules, (id: id, content: wanted, folder: folder)]);
    if (now.active == null) await c.setActive(SieveInclude.script);
    return MailRule.of(id, wanted);
  });

  @override
  Future<Result<MailRule>> update(String id, RuleContent content) => _run((c) async {
    final wanted = kept(content);
    _checkSupported(c, wanted);
    final folder = await _folderFor(wanted);
    final rules = (await _read(c)).rules;
    if (rules == null || !rules.any((r) => r.id == id)) throw const ImapFailed(NotFoundFailure());
    await _write(c, [for (final r in rules) r.id == id ? (id: id, content: wanted, folder: folder) : r]);
    return MailRule.of(id, wanted);
  });

  @override
  Future<Result<void>> delete(String id) => _run((c) async {
    final rules = (await _read(c)).rules;
    // Changed elsewhere, the script may say more than what the user saw and chose to delete.
    if (rules == null) throw const ImapFailed(NotFoundFailure());
    if (rules.any((r) => r.id == id)) {
      await _write(c, rules.where((r) => r.id != id).toList());
    }
  });

  @override
  Future<Result<void>> activate() => _run((c) async {
    final now = await _read(c);
    switch (_linkOf(now, c.capabilities.extensions)) {
      case RulesLink.on:
        return;
      case RulesLink.blocked || RulesLink.unreadable:
        throw const ImapFailed(RejectedFailure('the scripts on the server cannot run the Regole of Postino'));
      case RulesLink.confirm || RulesLink.off:
        final foreign = now.foreign;
        if (foreign == null) return c.setActive(SieveInclude.script);
        final changed = SieveInclude.addTo(foreign)!;
        await c.checkScript(changed);
        await c.putScript(now.active!, changed);
    }
  });

  @override
  Future<Result<List<String>>> matching(RuleContent content) => imapGuard(
    () => _imap((c, session) => SieveRuleMail(session, SieveRuleFolders(session)).matching(c, kept(content))),
  );

  @override
  Future<Result<void>> apply(RuleContent content, List<String> messageIds) => imapGuard(
    () => _imap((c, session) => SieveRuleMail(session, SieveRuleFolders(session)).apply(c, kept(content), messageIds)),
  );

  static RulesLink _linkOf(_Scripts now, Set<String> extensions) {
    final _Scripts(:rules, :active, :foreign) = now;
    if (rules == null) return RulesLink.unreadable;
    if (active == SieveInclude.script || foreign != null && SieveInclude.isIn(foreign)) return RulesLink.on;
    if (foreign != null && (!extensions.contains('include') || SieveInclude.addTo(foreign) == null)) {
      return RulesLink.blocked;
    }
    if (rules.isNotEmpty) return RulesLink.off;
    return foreign == null ? RulesLink.on : RulesLink.confirm;
  }

  /// The Regole there, when the server runs them or will do at the first one; else why a new one cannot be added now.
  static List<SieveRule> _checkLinked(ManageSieveClient c, _Scripts now) =>
      switch (_linkOf(now, c.capabilities.extensions)) {
        RulesLink.on => now.rules!,
        RulesLink.confirm || RulesLink.off => throw const ImapFailed(RulesConfirmFailure()),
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
      : await _imap((c, session) => SieveRuleFolders(session).pathFor(c, content));

  /// [body] on an IMAP connection of its own.
  Future<T> _imap<T>(Future<T> Function(ImapClient c, ImapSession session) body) async {
    final session = ImapSession(
      _accountId,
      _address,
      _keychain,
      connect: _connect,
      onBadCertificate: _onBadCertificate,
    );
    try {
      return await session.run((c) => body(c, session), setup: _timeout);
    } finally {
      await session.close();
    }
  }

  /// [body] on a ManageSieve connection of its own, logged in.
  Future<Result<T>> _run<T>(Future<T> Function(ManageSieveClient c) body) => imapGuard(() async {
    ManageSieveClient? client;
    try {
      final credentials = await PasswordCredentials.read(_keychain, _accountId);
      if (credentials == null) throw const ImapFailed(AuthFailure(reason: 'no password here'));
      client = await ManageSieveClient.open(
        _server?.host ?? credentials.servers.imap.host,
        _server?.port ?? ManageSieveClient.defaultPort,
        timeout: _timeout,
        onBadCertificate: _onBadCertificate,
        upgrade: _upgrade,
      );
      await client.authenticate(_address, credentials.password);
      return await body(client);
    } on ManageSieveException catch (e) {
      throw ImapFailed(await _failureOf(e));
    } finally {
      await client?.logout();
    }
  });

  /// The Failure of [e]. A service that does not answer, or refuses the login, is judged by the mail: if that fails too,
  /// the failure is its own (no network, a changed password).
  Future<Failure> _failureOf(ManageSieveException e) async {
    Future<Failure> unlessMail(RulesServerProblem problem) async =>
        switch (await imapGuard(() => _imap((_, _) async {}))) {
          Ok() => RulesServerFailure(problem),
          Err(:final failure) => failure,
        };
    return switch (e.error) {
      ManageSieveError.unreachable => await unlessMail(RulesServerProblem.missing),
      ManageSieveError.login || ManageSieveError.noLogin => await unlessMail(RulesServerProblem.login),
      ManageSieveError.notEncrypted => const RulesServerFailure(RulesServerProblem.notEncrypted),
      ManageSieveError.untrusted => const RulesServerFailure(RulesServerProblem.untrusted),
      ManageSieveError.referred => const RulesServerFailure(RulesServerProblem.referred),
      ManageSieveError.lost => const OfflineFailure(),
      ManageSieveError.refused => RejectedFailure(
        'the server refused the script${e.code == null ? '' : ': ${e.code}'}',
      ),
      ManageSieveError.protocol => UnexpectedFailure(e),
    };
  }
}
