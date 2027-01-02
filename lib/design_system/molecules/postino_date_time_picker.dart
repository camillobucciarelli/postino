// ignore: deprecated_member_use
import 'package:flutter/cupertino.dart' show CupertinoDatePicker;
// ignore: deprecated_member_use
import 'package:flutter/material.dart';

import '../atoms/postino_button.dart';
import '../atoms/postino_page_bound.dart';
import '../atoms/postino_panel_scope.dart';
import 'postino_dialog.dart';
import 'postino_dialog_actions.dart';

/// Asks for a day and a time from [earliest] on, starting at [initial], with the system's pickers: on iOS one wheel in a dialog named
/// [title], ending with [confirmLabel] and [cancelLabel]; elsewhere the day, then the time. Null when closed.
/// The time may be past when the day is today: the caller checks it.
Future<DateTime?> showPostinoDateTimePicker(
  BuildContext context, {
  required DateTime earliest,
  required DateTime initial,
  required String title,
  required String confirmLabel,
  required String cancelLabel,
}) async {
  if (Theme.of(context).platform == TargetPlatform.iOS) {
    var chosen = initial;
    return showPostinoDialog<DateTime>(
      context,
      title: title,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          SizedBox(
            height: 216,
            child: CupertinoDatePicker(
              use24hFormat: true,
              initialDateTime: initial,
              minimumDate: earliest,
              onDateTimeChanged: (d) => chosen = d,
            ),
          ),
          Builder(
            builder: (context) => PostinoDialogActions(
              children: [
                PostinoButton(
                  label: cancelLabel,
                  variant: PostinoButtonVariant.ghost,
                  onPressed: () => Navigator.of(context).pop(),
                ),
                PostinoButton(label: confirmLabel, onPressed: () => Navigator.of(context).pop(chosen)),
              ],
            ),
          ),
        ],
      ),
    );
  }
  final page = PostinoPageBound.pageOf(context);
  final day = await showDatePicker(
    context: context,
    initialDate: initial,
    firstDate: earliest,
    lastDate: DateTime(initial.year + 5, initial.month, initial.day),
    useRootNavigator: PostinoPanelScope.floats(context),
    builder: (context, child) => PostinoPageBound(page: page, child: child!),
  );
  if (day == null || !context.mounted) return null;
  final minutes = await showPostinoTimePicker(context, minutes: initial.hour * 60 + initial.minute);
  return minutes == null ? null : DateTime(day.year, day.month, day.day, 0, minutes);
}

/// Asks for a time of day with the system's picker, starting at [minutes] from midnight; null when closed. On 24
/// hours, as the app writes every time.
Future<int?> showPostinoTimePicker(BuildContext context, {required int minutes}) async {
  final page = PostinoPageBound.pageOf(context);
  final time = await showTimePicker(
    context: context,
    initialTime: TimeOfDay(hour: minutes ~/ 60, minute: minutes % 60),
    useRootNavigator: PostinoPanelScope.floats(context),
    builder: (context, child) => PostinoPageBound(
      page: page,
      child: MediaQuery(data: MediaQuery.of(context).copyWith(alwaysUse24HourFormat: true), child: child!),
    ),
  );
  return time == null ? null : time.hour * 60 + time.minute;
}
