import 'package:flutter/widgets.dart';

import '../../features/impostazioni/presentation/snooze_times_view.dart';
import 'impostazioni_page.dart';

/// `/impostazioni/posticipa`: Impostazioni › Orari di Posticipa.
class SnoozeTimesPage extends StatelessWidget {
  // ignore: use_primary_constructors, routefly legge il nome del widget dal testo della classe
  const SnoozeTimesPage({super.key});

  @override
  Widget build(BuildContext context) => SnoozeTimesView(onBack: () => goBackOrToPosta(context));
}
