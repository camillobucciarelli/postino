import 'dart:convert';

import '../../domain/oauth_grant.dart';
import '../../domain/platform_services.dart';
import '../sync/space_credentials.dart';

/// OAuth tokens of an Account (Gmail, Microsoft), under the same key for every Provider: they live only in the keychain, never in the database.
class const OAuthTokens({
  required final String access,
  required final String refresh,
  required final DateTime expiresAt,

  /// The scopes granted to [refresh]; empty for tokens saved before they were kept (#321), until a refresh tells them.
  final List<String> scopes = const [],

  /// [refresh] came from the synced file, not from a consent here (ADR 0019): said in the log if refused (#353).
  final bool synced = false,
}) implements SpaceCredentials {
  OAuthTokens.of(OAuthGrant g)
    : this(access: g.accessToken, refresh: g.refreshToken, expiresAt: g.expiresAt, scopes: g.scopes);

  /// The keychain item of [ownerId]: an Account, or a Spazio di sincronizzazione (ADR 0026).
  static String keychainKey(String ownerId) => 'oauth:$ownerId';

  static Future<OAuthTokens?> read(SecureStore keychain, String ownerId) async {
    final raw = await keychain.read(keychainKey(ownerId));
    if (raw == null) return null;
    final j = jsonDecode(raw) as Map<String, dynamic>;
    return OAuthTokens(
      access: j['access'] as String,
      refresh: j['refresh'] as String,
      expiresAt: DateTime.parse(j['expiresAt'] as String),
      scopes: [for (final s in j['scopes'] as List<dynamic>? ?? const []) s as String],
      synced: j['synced'] == true,
    );
  }

  /// Forgets the tokens of [ownerId]: the Account was removed, or the space disconnected.
  static Future<void> delete(SecureStore keychain, String ownerId) => keychain.delete(keychainKey(ownerId));

  @override
  Future<void> write(SecureStore keychain, String ownerId) => keychain.write(
    keychainKey(ownerId),
    jsonEncode({
      'access': access,
      'refresh': refresh,
      'expiresAt': expiresAt.toUtc().toIso8601String(),
      if (scopes.isNotEmpty) 'scopes': scopes,
      if (synced) 'synced': true,
    }),
  );

  /// Never the tokens: they must not end up in logs.
  @override
  String toString() => 'OAuthTokens';
}
