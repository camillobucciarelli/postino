import 'package:routefly/routefly.dart';

import '../main.dart' show routePaths;

// Every path that carries an id is built here. `changes` copies a value as it is, so each id is percent-encoded to
// stay one segment (IMAP ids have `/`, `?`, `#`, `%`); `Uri.pathSegments` decodes it where it is read.
String _fill(String path, Map<String, String> ids) =>
    path.changes({for (final MapEntry(:key, :value) in ids.entries) key: Uri.encodeComponent(value)});

/// The inbox of an Account.
String accountPath(String accountId) => _fill(routePaths.posta.$accountId.path, {'accountId': accountId});

/// The list of an Etichetta.
String labelPath(String accountId, String labelId) =>
    _fill(routePaths.posta.$accountId.etichetta.$labelId, {'accountId': accountId, 'labelId': labelId});

/// A Conversazione.
String conversationPath(String accountId, String conversationId) => _fill(
  routePaths.posta.$accountId.conversazione.$conversationId,
  {'accountId': accountId, 'conversationId': conversationId},
);

/// The composer of a Bozza.
String draftPath(String accountId, String messageId) =>
    _fill(routePaths.posta.$accountId.bozza.$messageId, {'accountId': accountId, 'messageId': messageId});

/// The automatic Etichette of an Account.
String autoLabelsPath(String accountId) =>
    _fill(routePaths.impostazioni.$accountId.etichette, {'accountId': accountId});

/// The Regole of an Account.
String rulesPath(String accountId) => _fill(routePaths.impostazioni.$accountId.regole, {'accountId': accountId});

/// The form of the Regola [ruleId], or of a new one.
String rulePath(String accountId, [String? ruleId]) => ruleId == null
    ? _fill(routePaths.impostazioni.$accountId.nuovaRegola, {'accountId': accountId})
    : _fill(routePaths.impostazioni.$accountId.regola.$ruleId, {'accountId': accountId, 'ruleId': ruleId});

/// The notifications of an Account.
String notificationSettingsPath(String accountId) =>
    _fill(routePaths.impostazioni.$accountId.notifiche, {'accountId': accountId});
