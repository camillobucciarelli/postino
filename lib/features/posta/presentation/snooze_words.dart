import 'package:intl/intl.dart';

import '../../../core/domain/snoozed.dart';
import '../../../i18n/strings.g.dart';

/// A momento di ritorno in words, seen at [now]: «oggi alle 18:00», «domani alle 08:00», «lun 2 nov alle 08:00», with
/// the year when it is another one.
String snoozeMoment(Translations t, DateTime until, DateTime now, String locale) {
  final d = until.toLocal();
  final n = now.toLocal();
  final time = DateFormat.Hm(locale).format(d);
  // Calendar days, in UTC so a DST change does not shorten one.
  final days = DateTime.utc(d.year, d.month, d.day).difference(DateTime.utc(n.year, n.month, n.day)).inDays;
  if (days == 0) return t.posticipa.today(time: time);
  if (days == 1) return t.posticipa.tomorrowAt(time: time);
  final day = (d.year == n.year ? DateFormat.MMMEd(locale) : DateFormat.yMMMEd(locale)).format(d);
  return t.posticipa.dayAt(day: day, time: time);
}

/// The time of a choice of the picker, seen at [now]; with its day when it is a week away or more: on a Sunday, «Lunedì»
/// is not tomorrow.
String snoozeTime(DateTime until, DateTime now, String locale) {
  final d = until.toLocal();
  final n = now.toLocal();
  final time = DateFormat.Hm(locale).format(d);
  final days = DateTime.utc(d.year, d.month, d.day).difference(DateTime.utc(n.year, n.month, n.day)).inDays;
  return days < 7 ? time : '${DateFormat.MMMd(locale).format(d)}, $time';
}

/// The sign of a Conversazione posticipata in a list: that it came back, or when it does.
String snoozeSign(Translations t, Snoozed snoozed, DateTime now, String locale) => snoozed.returnedAt != null
    ? t.posticipa.returned
    : t.posticipa.until(when: snoozeMoment(t, snoozed.until, now, locale));
