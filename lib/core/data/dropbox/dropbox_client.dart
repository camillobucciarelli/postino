import '../oauth/oauth_client.dart';

/// The app's Dropbox OAuth client, from `--dart-define`: it is never committed. A public client, limited to its own
/// folder: PKCE stands for the App secret, which Postino never has (ADR 0026).
class const DropboxClient(@override final String id) implements OAuthClient {
  const DropboxClient.fromEnvironment() : this(const String.fromEnvironment('DROPBOX_APP_KEY'));

  /// The page where the user signs in and lets Postino in.
  static final authorizeEndpoint = Uri.https('www.dropbox.com', '/oauth2/authorize');

  /// The callback scheme Dropbox reserves to the app on iOS, Android and macOS (`build.gradle.kts` has it too).
  String get scheme => 'db-$id';

  @override
  Uri get tokenEndpoint => Uri.https('api.dropboxapi.com', '/oauth2/token');

  @override
  Map<String, String> get fields => {'client_id': id};
}
