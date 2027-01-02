import 'package:flutter_test/flutter_test.dart';
import 'package:postino/core/domain/server_address.dart';

void main() {
  test('a host is a name or an address, without spaces or slashes', () {
    for (final host in ['mail.example.org', 'localhost', '192.0.2.1', '2001:db8::1', 'posta.città.it', 'my_mail.lan']) {
      expect(isServerHost(host), isTrue, reason: host);
    }
    for (final host in ['', 'mail example.org', 'mail\texample.org', 'https://mail.example.org', 'mail.example.org/']) {
      expect(isServerHost(host), isFalse, reason: host);
    }
  });

  test('a port goes from 1 to 65535', () {
    expect(
      [
        for (final text in ['1', ' 993 ', '65535']) serverPortOf(text),
      ],
      [1, 993, 65535],
    );
    expect([
      for (final text in ['0', '65536', '70000', '-1', '', 'x', '99.3']) serverPortOf(text),
    ], everyElement(isNull));
  });
}
