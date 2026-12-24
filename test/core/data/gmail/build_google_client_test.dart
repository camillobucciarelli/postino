// Which of the build's two Google clients is used (officina's names): the desktop one, with its secret, on Windows and
// Linux; the iOS-type one, without any secret, elsewhere.

import 'package:flutter_test/flutter_test.dart';
import 'package:postino/core/data/gmail/build_google_client.dart';
import 'package:postino/core/data/gmail/google_client.dart';

void main() {
  GoogleClient client({required bool desktop}) =>
      BuildGoogleClient(appId: 'app', desktopId: 'desktop', desktopSecret: 's3cret', desktop: desktop);

  test('Windows and Linux: the desktop client and its secret', () {
    expect(client(desktop: true).id, 'desktop');
    expect(client(desktop: true).fields, {'client_id': 'desktop', 'client_secret': 's3cret'});
  });

  test('elsewhere: the iOS-type client, never the desktop secret', () {
    expect(client(desktop: false).id, 'app');
    expect(client(desktop: false).fields, {'client_id': 'app'});
  });
}
