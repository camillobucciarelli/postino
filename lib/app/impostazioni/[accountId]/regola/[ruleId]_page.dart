// ignore_for_file: file_names
import 'package:flutter/widgets.dart';
import 'package:routefly/routefly.dart';

import '../../../../features/impostazioni/presentation/rule_page_view.dart';
import '../../../posta/route_query.dart';
import '../../impostazioni_page.dart';

/// `/impostazioni/<account>/regola/<id>`: the form of a Regola, over the list.
class RulePage extends StatelessWidget {
  // ignore: use_primary_constructors, routefly legge il nome del widget dal testo della classe
  const RulePage({super.key});

  @override
  Widget build(BuildContext context) => RulePageView(
    accountId: Routefly.query.param('accountId'),
    ruleId: Routefly.query.param('ruleId'),
    onClose: ([write]) => goBackOrToPosta(context, write),
  );
}
