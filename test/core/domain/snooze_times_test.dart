import 'package:flutter_test/flutter_test.dart';
import 'package:postino/core/domain/snooze_times.dart';

void main() {
  Map<SnoozeChoice, DateTime> at(DateTime now, [SnoozeTimes times = snoozeTimesDefault]) => {
    for (final (choice, until) in snoozeChoices(now, times)) choice: until,
  };

  test('in the day: this evening, tomorrow morning, next Monday morning', () {
    // A Wednesday.
    expect(at(DateTime(2026, 10, 28, 12)), {
      SnoozeChoice.tonight: DateTime(2026, 10, 28, 18),
      SnoozeChoice.tomorrow: DateTime(2026, 10, 29, 8),
      SnoozeChoice.monday: DateTime(2026, 11, 2, 8),
    });
  });

  test('from 17 Stasera is Domani sera', () {
    expect(at(DateTime(2026, 10, 28, 16, 59)).keys.first, SnoozeChoice.tonight);
    final evening = at(DateTime(2026, 10, 28, 17));
    expect(evening.keys.first, SnoozeChoice.tomorrowNight);
    expect(evening.values.first, DateTime(2026, 10, 29, 18));
  });

  test('Lunedì is never tomorrow, which is Domani', () {
    // Sunday, then Monday, then Saturday.
    expect(at(DateTime(2026, 11, 1, 12))[SnoozeChoice.monday], DateTime(2026, 11, 9, 8));
    expect(at(DateTime(2026, 11, 2, 12))[SnoozeChoice.monday], DateTime(2026, 11, 9, 8));
    expect(at(DateTime(2026, 10, 31, 12))[SnoozeChoice.monday], DateTime(2026, 11, 2, 8));
  });

  test('the times of the Impostazioni', () {
    final chosen = at(DateTime(2026, 10, 28, 12), (morning: 9 * 60 + 30, evening: 20 * 60));
    expect(chosen[SnoozeChoice.tonight], DateTime(2026, 10, 28, 20));
    expect(chosen[SnoozeChoice.tomorrow], DateTime(2026, 10, 29, 9, 30));
  });
}
