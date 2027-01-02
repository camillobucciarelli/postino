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
import 'rules_turns.dart';

/// What a Provider says of its Regole.
typedef _Reading = ({List<MailRule> rules, RulesStatus status});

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

  final _turns = RulesTurns();

  /// The permission being asked, by Account.
  final _allowing = <String, Future<Result<void>>>{};

  @override
  bool supports(Account account) => rulesOn(account.provider);

  @override
  Uri? webPage(Account account) => rulesPageOf(account);

  @override
  Stream<List<MailRule>?> watch(String accountId) => _cache.watch(accountId);

  @override
  Future<Result<RulesStatus>> refresh(String accountId) => _guarded(
    () async => switch (await _read(accountId, _backendFor(accountId))) {
      Ok(:final value) => Ok(value.status),
      Err(:final failure) => Err(failure),
    },
  );

  /// Reads from the Provider and keeps what it says, unless a write came meanwhile.
  Future<Result<_Reading>> _read(String accountId, RulesBackend backend) async {
    final writes = _writes[accountId];
    final read = backend is RulesByScript ? await backend.read() : await _listOf(backend);
    final current = _writes[accountId] == writes;
    switch (read) {
      case Ok(value: (:final rules, :final status)):
        if (current) {
          await _cache.write(accountId, rules);
          _statuses[accountId] = Ok(status);
        }
        return read;
      case Err(:final failure):
        if (current && failure is RulesServerFailure) _statuses[accountId] = Err(failure);
        return read;
    }
  }

  static Future<Result<_Reading>> _listOf(RulesBackend backend) async => switch (await backend.list()) {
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
  Future<Result<void>> activate(String accountId, {required bool foreign}) => _guarded(() {
    final backend = _backendFor(accountId);
    return _inTurn(accountId, backend, () => _activate(accountId, backend, foreign: foreign));
  });

  Future<Result<void>> _activate(String accountId, RulesBackend backend, {required bool foreign}) async {
    if (backend is! RulesByScript) return const Ok(null);
    final activated = await backend.activate(foreign: foreign);
    activated is Ok ? _running(accountId) : _forget(accountId);
    return activated;
  }

  /// [write] after the others of the Account, where each one writes the whole script. Elsewhere at once: it may wait for
  /// the user to give a permission.
  Future<Result<T>> _inTurn<T>(String accountId, RulesBackend backend, Future<Result<T>> Function() write) =>
      backend is RulesByScript ? _turns.take(accountId, write) : write();

  /// The server runs the Regole of Postino: a write has just seen to it.
  void _running(String accountId) {
    _stale(accountId);
    if (_statuses[accountId] case Ok(:final value)) _statuses[accountId] = Ok(value.running);
  }

  /// The server is not as it was said to be: [status] asks again.
  void _forget(String accountId) {
    _stale(accountId);
    _statuses.remove(accountId);
  }

  @override
  Stream<RulesServer?> watchServer(String accountId) => _servers.watch(accountId);

  @override
  Future<void> setServer(String accountId, RulesServer? server) async {
    await _servers.write(accountId, server);
    _forget(accountId);
    unawaited(_asking.remove(accountId));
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
    RuleContent wanted, {
    MailRule? replacing,
    List<String> messageIds = const [],
    RulesConfirmFailure? confirmed,
  }) async {
    if (replacing != null && !replacing.editable) throw ArgumentError('not a Regola of Postino');
    return _guarded(() async {
      final backend = _backendFor(accountId);
      final content = backend.kept(wanted);
      final written = await _inTurn(accountId, backend, () async {
        if (confirmed != null) {
          final activated = await _activate(accountId, backend, foreign: confirmed.foreign);
          if (activated case Err(:final failure)) return Err<bool>(failure);
        }
        return _write(accountId, backend, content, replacing);
      });
      switch (written) {
        case Ok(value: final oldKept):
          final mailFailed = messageIds.isNotEmpty && !await _apply(accountId, backend, content, messageIds);
          return Ok(RuleSaved(oldKept: oldKept, mailFailed: mailFailed));
        case Err(:final failure):
          return Err(failure);
      }
    });
  }

  /// Applies [content] once to the messages already there; false when it failed.
  Future<bool> _apply(String accountId, RulesBackend backend, RuleContent content, List<String> messageIds) async {
    Future<Result<void>> apply() => backend.apply(content, messageIds);
    final applied = await (content.delete ? _sync.movingOnProvider(accountId, messageIds, apply) : apply());
    unawaited(_sync.syncAll());
    return applied is Ok;
  }

  /// Writes the Regola on the Provider, in place of [replacing] if given; whether that one is still there too.
  Future<Result<bool>> _write(String accountId, RulesBackend backend, RuleContent content, MailRule? replacing) async {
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
      switch (await _allowed(accountId, backend, () => _create(accountId, backend, content))) {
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
    return Ok(oldKept);
  }

  @override
  Future<Result<void>> delete(String accountId, MailRule rule) async {
    if (!rule.editable) throw ArgumentError('not a Regola of Postino');
    return _guarded(() {
      final backend = _backendFor(accountId);
      return _inTurn(accountId, backend, () async {
        final result = await _allowed(accountId, backend, () => backend.delete(rule.id));
        if (result is Ok) {
          await _changed(accountId, (rules) => rules.where((r) => r.id != rule.id).toList());
        }
        return result;
      });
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
  /// refuses as a double. One that the server has but does not run is not created yet: the user is asked to turn it on.
  Future<Result<MailRule>> _create(String accountId, RulesBackend backend, RuleContent content) async {
    final created = await backend.create(content);
    switch (created) {
      case Ok():
        _running(accountId);
        return created;
      case Err(failure: RulesScopeFailure()):
        return created;
      case Err(failure: RulesConfirmFailure()):
        _forget(accountId);
        return created;
      case Err(:final failure):
        _stale(accountId);
        switch (await _read(accountId, backend)) {
          case Ok(value: (:final rules, :final status)):
            final there = rules.where((r) => r.editable && r.content == content).firstOrNull;
            return switch (status.link) {
              _ when there == null => created,
              RulesLink.on => Ok(there),
              RulesLink.confirm || RulesLink.off => Err(RulesConfirmFailure(foreign: status.foreign)),
              RulesLink.blocked || RulesLink.unreadable => created,
            };
          case Err():
            return failure is OfflineFailure || failure is UnexpectedFailure ? const Err(RuleUnsureFailure()) : created;
        }
    }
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
