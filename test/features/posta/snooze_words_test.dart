import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:postino/features/posta/presentation/snooze_words.dart';

void main() {
  setUpAll(() => initializeDateFormatting('it'));

  test('a choice a week away or more says its day: on a Sunday, Lunedì is not tomorrow', () {
    final monday = DateTime(2026, 11, 9, 8);
    expect(snoozeTime(monday, DateTime(2026, 11, 1, 12), 'it'), '9 nov, 08:00', reason: 'a Sunday');
    expect(snoozeTime(monday, DateTime(2026, 11, 2, 12), 'it'), '9 nov, 08:00', reason: 'a Monday');
    expect(snoozeTime(monday, DateTime(2026, 11, 3, 12), 'it'), '08:00');
  });
}
