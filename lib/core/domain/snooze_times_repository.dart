import 'snooze_times.dart';

/// The times of day of the momenti di ritorno: an Impostazione di Postino, the same for every Account (ADR 0016).
abstract interface class SnoozeTimesRepository() {
  /// Interfaccia: nessuno stato da costruire.
  this;

  /// The times, now and after each change; [snoozeTimesDefault] until chosen.
  Stream<SnoozeTimes> watch();

  /// Sets the time of the morning, in minutes from midnight.
  Future<void> setMorning(int minutes);

  /// Sets the time of the evening, in minutes from midnight.
  Future<void> setEvening(int minutes);
}
