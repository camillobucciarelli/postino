import '../oauth/oauth_client.dart';
import 'build_google_client.dart';

/// The app's Google OAuth client, from `--dart-define`: it is never committed.
class const GoogleClient(
  @override final String id, [

  /// Only "Desktop app" clients (Windows/Linux loopback) have one; Google does not treat it as secret.
  final String secret = '',
]) implements OAuthClient {
  /// The client this build was given for the platform it runs on.
  const factory GoogleClient.fromEnvironment() = BuildGoogleClient;

  @override
  Uri get tokenEndpoint => Uri.parse('https://oauth2.googleapis.com/token');

  @override
  Map<String, String> get fields => {'client_id': id, if (secret.isNotEmpty) 'client_secret': secret};
}
