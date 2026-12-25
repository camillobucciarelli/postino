import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:get_it/get_it.dart';
import 'package:intl/intl.dart';
import 'package:signals_flutter/signals_flutter.dart';

import '../../../core/domain/snooze_times.dart';
import '../../../core/domain/snooze_times_repository.dart';
import '../../../design_system/design_system.dart';
import '../../../i18n/strings.g.dart';
import 'escape_to_go_back.dart';

/// Impostazioni › Orari di Posticipa (#443): the time of the morning and of the evening the picker and the notification
/// offer, for every Account. Esc and the back arrow call [onBack]; routing is the caller's.
class const SnoozeTimesView({super.key, required final VoidCallback onBack}) extends StatefulWidget {
  @override
  State<SnoozeTimesView> createState() => _SnoozeTimesViewState();
}

class _SnoozeTimesViewState() extends State<SnoozeTimesView> {
  final _repository = GetIt.I<SnoozeTimesRepository>();
  late final _times = streamSignal(_repository.watch);

  @override
  void dispose() {
    _times.dispose();
    super.dispose();
  }

  Future<void> _choose(int minutes, Future<void> Function(int minutes) set) async {
    final chosen = await showPostinoTimePicker(context, minutes: minutes);
    if (chosen != null) await set(chosen);
  }

  String _written(int minutes) =>
      DateFormat.Hm(Localizations.localeOf(context).languageCode).format(DateTime(2000, 1, 1, 0, minutes));

  @override
  Widget build(BuildContext context) => EscapeToGoBack(
    onBack: widget.onBack,
    child: SignalBuilder(
      builder: (context) {
        final t = context.t.posticipa;
        final (:morning, :evening) = _times.value.value ?? snoozeTimesDefault;
        return PostinoSettingsPage(
          title: t.settingsTitle,
          onBack: widget.onBack,
          intro: t.settingsIntro,
          sections: [
            PostinoSettingsItem(
              key: const ValueKey('snooze-morning'),
              title: t.morning,
              subtitle: t.morningUse(time: _written(morning)),
              onTap: () => unawaited(_choose(morning, _repository.setMorning)),
            ),
            PostinoSettingsItem(
              key: const ValueKey('snooze-evening'),
              title: t.evening,
              subtitle: t.eveningUse(time: _written(evening)),
              onTap: () => unawaited(_choose(evening, _repository.setEvening)),
            ),
          ],
        );
      },
    ),
  );
}
