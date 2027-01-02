import 'dart:async';

import 'package:injectable/injectable.dart';

import '../../domain/account.dart';
import '../../domain/accounts_repository.dart';
import '../../domain/mail_sync.dart';
import '../../domain/result.dart';
import '../../domain/rules/mail_rule.dart';
import '../../domain/rules/rule_content.dart';
import '../../domain/rules/rule_saved.dart';
import '../../domain/rules/rules_backend.dart';
import '../../domain/rules/rules_by_script.dart';
import '../../domain/rules/rules_in_place.dart';
import '../../domain/rules/rules_repository.dart';
import '../../domain/rules/rules_server.dart';
import '../../domain/rules/rules_status.dart';
import '../postino_database.dart';
import 'rules_backend_factory.dart';
import 'rules_cache.dart';
import 'rules_server_store.dart';

@LazySingleton(as: RulesRepository)
class RulesService(
  PostinoDatabase db,
  final AccountsRepository _accounts,
  final MailSync _sync, {
  @ignoreParam final RulesBackend Function(String accountId) _backendFor = rulesBackendFor,
}) implements RulesRepository {
  this : _cache = RulesCache(db), _servers = RulesServerStore(db);

  final RulesCache _cache;
  final RulesServerStore _servers;

  /// How many writes of each Account reached the Provider, and changes of its server: a list read before one is stale.
  final _writes = <String, int>{};

  /// What each IMAP server said last, no service included, and the readings [status] waits for.
  final _statuses = <String, Result<RulesStatus>>{};
  final _asking = <String, Future<Result<RulesStatus>>>{};

  /// The permission being asked, by Account.
  final _allowing = <String, Future<Result<void>>>{};

  @override
  bool supports(Account account) => rulesOn(account.provider);

  @override
  Uri? webPage(Account account) => rulesPageOf(account);

  @override
  Stream<List<MailRule>?> watch(String accountId) => _cache.watch(accountId);

  @override
  Future<Result<RulesStatus>> refresh(String accountId) => _guarded(() async {
    final writes = _writes[accountId];
    final backend = _backendFor(accountId);
    final read = backend is RulesByScript ? await backend.read() : await _listOf(backend);
    final current = _writes[accountId] == writes;
    switch (read) {
      case Ok(value: (:final rules, :final status)):
        if (current) {
          await _cache.write(accountId, rules);
          _statuses[accountId] = Ok(status);
        }
        return Ok(status);
      case Err(:final failure):
        if (current && failure is RulesServerFailure) _statuses[accountId] = Err(failure);
        return Err(failure);
    }
  });

  static Future<Result<({List<MailRule> rules, RulesStatus status})>> _listOf(RulesBackend backend) async =>
      switch (await backend.list()) {
        Ok(:final value) => Ok((rules: value, status: const RulesStatus(link: RulesLink.on))),
        Err(:final failure) => Err(failure),
      };

  @override
  Future<Result<RulesStatus>> status(String accountId) async {
    if (_backendFor(accountId) is! RulesByScript) return const Ok(RulesStatus(link: RulesLink.on));
    return _statuses[accountId] ??
        await (_asking[accountId] ??= refresh(accountId).whenComplete(() => unawaited(_asking.remove(accountId))));
  }

  @override
  Future<Result<void>> activate(String accountId, {required bool foreign}) => _guarded(() async {
    final backend = _backendFor(accountId);
    return backend is RulesByScript ? await backend.activate(foreign: foreign) : const Ok(null);
  });

  @override
  Stream<RulesServer?> watchServer(String accountId) => _servers.watch(accountId);

  @override
  Future<void> setServer(String accountId, RulesServer? server) async {
    await _servers.write(accountId, server);
    _stale(accountId);
    unawaited(_asking.remove(accountId));
    _statuses.remove(accountId);
  }

  @override
  Future<Result<void>> allow(String accountId) {
    late final Future<Result<void>> asked;
    asked = _guarded(() => _accounts.grantRulesAccess(accountId)).whenComplete(() {
      if (identical(_allowing[accountId], asked)) unawaited(_allowing.remove(accountId));
    });
    return _allowing[accountId] = asked;
  }

  @override
  Future<Result<void>>? allowing(String accountId) => _allowing[accountId];

  @override
  RuleContent kept(String accountId, RuleContent content) => _backendFor(accountId).kept(content);

  @override
  Future<Result<List<String>>> matching(String accountId, RuleContent content) =>
      _backendFor(accountId).matching(content);

  @override
  Future<Result<RuleSaved>> save(
    String accountId,
    RuleContent content, {
    MailRule? replacing,
    List<String> messageIds = const [],
    RulesConfirmFailure? confirmed,
  }) async {
    if (replacing != null && !replacing.editable) throw ArgumentError('not a Regola of Postino');
    return _guarded(() async {
      if (confirmed != null) {
        if (await activate(accountId, foreign: confirmed.foreign) case Err(:final failure)) return Err(failure);
      }
      return _save(accountId, content, replacing, messageIds);
    });
  }

  Future<Result<RuleSaved>> _save(
    String accountId,
    RuleContent wanted,
    MailRule? replacing,
    List<String> messageIds,
  ) async {
    final backend = _backendFor(accountId);
    final content = backend.kept(wanted);
    var oldKept = false;
    // Unchanged, there is nothing to write: Gmail refuses a second filter that says the same.
    if (replacing != null && replacing.content != content && backend is RulesInPlace) {
      switch (await _allowed(accountId, backend, () => backend.update(replacing.id, content))) {
        case Ok(value: final changed):
          await _changed(accountId, (rules) => [for (final r in rules) r.id == replacing.id ? changed : r]);
        case Err(:final failure):
          return Err(failure);
      }
    } else if (replacing == null || replacing.content != content) {
      final MailRule created;
      switch (await _allowed(accountId, backend, () => _create(backend, content))) {
        case Ok(:final value):
          created = value;
        case Err(:final failure):
          return Err(failure);
      }
      // The new one first: an edit cut short leaves two Regole, never none.
      if (replacing != null) oldKept = !await _gone(backend, replacing.id);
      await _changed(
        accountId,
        (rules) => [
          for (final r in rules)
            if (r.id == replacing?.id) ...[if (oldKept) r, created] else if (r.id != created.id) r,
          if (!rules.any((r) => r.id == replacing?.id)) created,
        ],
      );
    }
    var mailFailed = false;
    if (messageIds.isNotEmpty) {
      Future<Result<void>> apply() => backend.apply(content, messageIds);
      final applied = content.delete ? _sync.movingOnProvider(accountId, messageIds, apply) : apply();
      mailFailed = await applied is Err;
      unawaited(_sync.syncAll());
    }
    return Ok(RuleSaved(oldKept: oldKept, mailFailed: mailFailed));
  }

  @override
  Future<Result<void>> delete(String accountId, MailRule rule) async {
    if (!rule.editable) throw ArgumentError('not a Regola of Postino');
    return _guarded(() async {
      final backend = _backendFor(accountId);
      final result = await _allowed(accountId, backend, () => backend.delete(rule.id));
      if (result is Ok) {
        await _changed(accountId, (rules) => rules.where((r) => r.id != rule.id).toList());
      }
      return result;
    });
  }

  /// [write], whose every error is an answer: the list waits for it (the Portachiavi or the database can throw).
  static Future<Result<T>> _guarded<T>(Future<Result<T>> Function() write) async {
    try {
      return await write();
    } on Object catch (e, s) {
      return Err(UnexpectedFailure(e, s));
    }
  }

  /// Creates the Regola, or finds it: the answer may be what got lost, now or at an earlier try, which Gmail then
  /// refuses as a double.
  static Future<Result<MailRule>> _create(RulesBackend backend, RuleContent content) async {
    final created = await backend.create(content);
    if (created case Err(:final failure) when failure is! RulesScopeFailure && failure is! RulesConfirmFailure) {
      return switch (await backend.list()) {
        Ok(:final value) => switch (value.where((r) => r.editable && r.content == content).firstOrNull) {
          final there? => Ok(there),
          null => created,
        },
        Err() => failure is OfflineFailure || failure is UnexpectedFailure ? const Err(RuleUnsureFailure()) : created,
      };
    }
    return created;
  }

  /// [write], and once more after the user grants the permission it lacked, where a write may ask.
  Future<Result<T>> _allowed<T>(String accountId, RulesBackend backend, Future<Result<T>> Function() write) async {
    final result = await write();
    if (result case Err(failure: RulesScopeFailure()) when backend.writesAskPermission) {
      if (await _accounts.grantRulesAccess(accountId) case Err(:final failure)) return Err(failure);
      return write();
    }
    return result;
  }

  /// Deletes the Regola [id]: whether it is gone, even when only the answer got lost.
  Future<bool> _gone(RulesBackend backend, String id) async {
    if (await backend.delete(id) is Ok) return true;
    return switch (await backend.list()) {
      Ok(:final value) => !value.any((r) => r.id == id),
      Err() => false,
    };
  }

  void _stale(String accountId) => _writes.update(accountId, (n) => n + 1, ifAbsent: () => 1);

  Future<void> _changed(String accountId, List<MailRule> Function(List<MailRule>) change) async {
    _stale(accountId);
    await _cache.update(accountId, change);
  }
}
