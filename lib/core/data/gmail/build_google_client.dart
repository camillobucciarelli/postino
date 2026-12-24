import '../oauth/oauth_browser.dart';
import 'google_client.dart';

/// The build's two clients: every platform gets the same `--dart-define`s, so the choice is made here, at run time. A
/// "Desktop app" client on Windows and Linux ([loopbackRedirectPlatform]), the iOS-type one elsewhere (README).
class const BuildGoogleClient({
  final String _appId = const String.fromEnvironment('GOOGLE_CLIENT_ID'),
  final String _desktopId = const String.fromEnvironment('GOOGLE_DESKTOP_CLIENT_ID'),
  final String _desktopSecret = const String.fromEnvironment('GOOGLE_DESKTOP_CLIENT_SECRET'),

  /// Overrides [loopbackRedirectPlatform], for tests.
  final bool? _desktop,
}) extends GoogleClient {
  this : super('');

  bool get _isDesktop => _desktop ?? loopbackRedirectPlatform;

  @override
  String get id => _isDesktop ? _desktopId : _appId;

  @override
  String get secret => _isDesktop ? _desktopSecret : '';
}
