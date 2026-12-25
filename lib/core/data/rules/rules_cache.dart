import 'dart:convert';

import '../../domain/rules/mail_rule.dart';
import '../../domain/rules/rule_trait.dart';
import '../json_objects.dart';
import '../postino_database.dart';

/// The latest list of the Regole of each Account (ADR 0010), to read offline: on this device only, gone with the
/// Account.
class RulesCache(final PostinoDatabase _db) {
  static String _key(String accountId) => 'rules.$accountId';

  Stream<List<MailRule>?> watch(String accountId) => _db.deviceSettingsDao.watch(_key(accountId)).map(_decode);

  Future<List<MailRule>?> read(String accountId) async => _decode(await _db.deviceSettingsDao.read(_key(accountId)));

  /// Not for an Account removed meanwhile.
  Future<void> write(String accountId, List<MailRule> rules) => _db.transaction(() async {
    if (!await _db.accountsDao.exists(accountId)) return;
    await _db.deviceSettingsDao.write(_key(accountId), jsonEncode([for (final r in rules) _encode(r)]));
  });

  /// [change] applied to the latest list, with no other write in between.
  Future<void> update(String accountId, List<MailRule> Function(List<MailRule>) change) =>
      _db.transaction(() async => write(accountId, change(await read(accountId) ?? const [])));

  Future<void> forget(String accountId) => _db.deviceSettingsDao.write(_key(accountId), null);

  static Map<String, dynamic> _encode(MailRule r) => {
    'id': r.id,
    'editable': r.editable,
    'enabled': r.enabled,
    'stops': r.stops,
    'conditions': [for (final t in r.conditions) _encodeTrait(t)],
    'actions': [for (final t in r.actions) _encodeTrait(t)],
  };

  static Map<String, dynamic> _encodeTrait(RuleTrait t) => {'kind': t.kind.name, 'value': t.value};

  /// Null, as before the first list, for a text written by another version of Postino.
  static List<MailRule>? _decode(String? raw) {
    if (raw == null) return null;
    try {
      return [
        for (final j in jsonObjects(jsonDecode(raw)))
          MailRule(
            id: j['id'] as String,
            conditions: _traits(j['conditions']),
            actions: _traits(j['actions']),
            editable: j['editable'] as bool,
            // Absent in a list saved before Outlook had Regole.
            enabled: j['enabled'] as bool? ?? true,
            stops: j['stops'] as bool? ?? false,
          ),
      ];
    } on Object {
      return null;
    }
  }

  static List<RuleTrait> _traits(Object? json) => [
    for (final j in jsonObjects(json))
      RuleTrait(RuleTraitKind.values.byName(j['kind'] as String), j['value'] as String),
  ];
}
