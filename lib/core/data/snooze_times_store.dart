import 'package:injectable/injectable.dart';

import '../domain/platform_services.dart';
import '../domain/snooze_times.dart';
import '../domain/snooze_times_repository.dart';
import 'postino_database.dart';

/// The voci `snooze_times/morning` and `snooze_times/evening` of the Impostazioni di Postino (ADR 0016): each holds
/// the minutes from midnight. A missing, removed or impossible value reads as the default.
@LazySingleton(as: SnoozeTimesRepository)
class SnoozeTimesStore(final PostinoDatabase _db, final Clock _clock) implements SnoozeTimesRepository {
  static const _prefix = 'snooze_times/';
  static const _morning = '${_prefix}morning';
  static const _evening = '${_prefix}evening';

  @override
  Stream<SnoozeTimes> watch() => _db.postinoSettingsDao.watchPrefix(_prefix).map((rows) {
    int of(String key, int fallback) {
      final minutes = int.tryParse(rows.where((r) => r.key == key).firstOrNull?.value ?? '');
      return minutes != null && minutes >= 0 && minutes < 24 * 60 ? minutes : fallback;
    }

    return (morning: of(_morning, snoozeTimesDefault.morning), evening: of(_evening, snoozeTimesDefault.evening));
  });

  @override
  Future<void> setMorning(int minutes) => _db.postinoSettingsDao.write(_morning, '$minutes', at: _clock.now());

  @override
  Future<void> setEvening(int minutes) => _db.postinoSettingsDao.write(_evening, '$minutes', at: _clock.now());
}
