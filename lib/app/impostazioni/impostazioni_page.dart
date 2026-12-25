import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:routefly/routefly.dart';

import '../../features/account/presentation/account_choices.dart';
import '../../features/impostazioni/presentation/settings_index_view.dart';
import '../../main.dart' show routePaths;
import '../report_problem.dart';
import '../route_paths.dart';

/// `/impostazioni`: the Impostazioni, pushed over the Posta views; back pops to them.
class ImpostazioniPage extends StatelessWidget {
  // ignore: use_primary_constructors, routefly legge il nome del widget dal testo della classe
  const ImpostazioniPage({super.key});

  @override
  Widget build(BuildContext context) => SettingsIndexView(
    // Opened by a link with nothing under it: back to the Posta unificata.
    onBack: () => goBackOrToPosta(context),
    onOpenDevice: () => unawaited(Routefly.push<void>(routePaths.impostazioni.dispositivo)),
    onOpenSwipe: () => unawaited(Routefly.push<void>(routePaths.impostazioni.scorrimento)),
    onOpenSnoozeTimes: () => unawaited(Routefly.push<void>(routePaths.impostazioni.posticipa)),
    onReportProblem: reportProblem,
    onAddAccount: () => unawaited(showAddAccountDialog(context)),
    onOpenAutoLabels: (accountId) => unawaited(Routefly.push<void>(autoLabelsPath(accountId))),
    onOpenRules: (accountId) => unawaited(Routefly.push<void>(rulesPath(accountId))),
    onOpenNotifications: (accountId) => unawaited(Routefly.push<void>(notificationSettingsPath(accountId))),
  );
}

/// Back to the page the Impostazioni were pushed over, giving it [result], or to the Posta unificata when nothing is
/// under them.
void goBackOrToPosta(BuildContext context, [Object? result]) => Navigator.of(context).canPop()
    ? Routefly.pop<Object?>(context, result: result)
    : Routefly.navigate(routePaths.posta.path);
