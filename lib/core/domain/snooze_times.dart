/// The times of day of the momenti di ritorno (#443), in minutes from midnight: an Impostazione di Postino, the same
/// everywhere («Domani» from a notification too).
typedef SnoozeTimes = ({int morning, int evening});

/// Domani and Lunedì at 08:00, Stasera at 18:00, until the user chooses.
const snoozeTimesDefault = (morning: 8 * 60, evening: 18 * 60);

/// A momento di ritorno the picker offers.
enum SnoozeChoice() {
  /// Oggi, alla sera.
  tonight,

  /// Domani sera: al posto di [tonight] quando la sera è vicina o passata.
  tomorrowNight,

  /// Domani mattina.
  tomorrow,

  /// Il primo lunedì dopo domani, al mattino.
  monday,
}

/// The momenti to offer at [now] (local time), in the order of the picker: from one hour before the evening Stasera
/// is Domani sera.
List<(SnoozeChoice, DateTime)> snoozeChoices(DateTime now, SnoozeTimes times) {
  // The constructor, not a Duration: a day of a clock change has not 24 hours.
  DateTime at(int days, int minutes) => DateTime(now.year, now.month, now.day + days, 0, minutes);
  final late = !now.isBefore(at(0, times.evening - 60));
  // Never tomorrow itself: that is Domani.
  final monday = switch (DateTime.monday - now.weekday + 7) {
    final days when days < 2 => days + 7,
    final days => days,
  };
  return [
    late ? (SnoozeChoice.tomorrowNight, at(1, times.evening)) : (SnoozeChoice.tonight, at(0, times.evening)),
    (SnoozeChoice.tomorrow, snoozeTomorrow(now, times)),
    (SnoozeChoice.monday, at(monday, times.morning)),
  ];
}

/// «Domani»: also what Posticipa of a notification means, which cannot ask.
DateTime snoozeTomorrow(DateTime now, SnoozeTimes times) =>
    DateTime(now.year, now.month, now.day + 1, 0, times.morning);
