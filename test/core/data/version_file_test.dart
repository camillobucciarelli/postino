// The release's version file (#287): newer, same, older or malformed against the installed build.

import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:postino/core/data/version_file.dart';

const _installed = 1002001;
final _apk = Uri.parse('https://postino.example/android/1.3.0/Postino-1.3.0.apk');

String _file({String version = '1.3.0', Object build = 1003000, String? url}) =>
    jsonEncode({'version': version, 'build': build, 'url': url ?? '$_apk'});

void main() {
  test('a newer build: its version and url', () {
    expect(newerVersion(_file(), installed: _installed), (version: '1.3.0', build: 1003000, url: _apk));
  });

  for (final (name, build) in [('the same', _installed), ('an older', _installed - 1)]) {
    test('$name build: nothing', () {
      expect(newerVersion(_file(build: build), installed: _installed), isNull);
    });
  }

  test("iOS's App Store page", () {
    final store = Uri.parse('https://apps.apple.com/app/id1234567890');
    expect(newerVersion(_file(url: '$store'), installed: _installed)?.url, store);
  });

  test('storeOnly: the legacy TestFlight url is no update; other non-https urls still fail', () {
    expect(newerVersion(_file(url: 'itms-beta://'), installed: _installed, storeOnly: true), isNull);
    expect(
      () => newerVersion(_file(url: 'http://x.example/p'), installed: _installed, storeOnly: true),
      throwsFormatException,
    );
  });

  for (final (name, body) in [
    ('not JSON', 'oops'),
    ('a list', '[]'),
    ('no build', jsonEncode({'version': '1.3.0', 'url': '$_apk'})),
    ('a build in letters', _file(build: '1003000')),
    ('a version that is not X.Y.Z', _file(version: '1.3.0 <b>')),
    ('a plain http url', _file(url: 'http://postino.example/p.apk')),
    ('a javascript url', _file(url: 'javascript:alert(1)')),
    ('the TestFlight url of before the App Store (#323)', _file(url: 'itms-beta://')),
  ]) {
    test('malformed, $name: FormatException', () {
      expect(() => newerVersion(body, installed: _installed), throwsFormatException);
    });
  }
}
