// ignore_for_file: file_names
import 'package:flutter/widgets.dart';
import 'package:routefly/routefly.dart';

import '../../../features/impostazioni/presentation/rule_page_view.dart';
import '../../posta/route_query.dart';
import '../impostazioni_page.dart';

/// `/impostazioni/<account>/nuova_regola`: the form of a new Regola, over the list.
class NewRulePage extends StatelessWidget {
  // ignore: use_primary_constructors, routefly legge il nome del widget dal testo della classe
  const NewRulePage({super.key});

  @override
  Widget build(BuildContext context) =>
      RulePageView(accountId: Routefly.query.param('accountId'), onClose: ([saved]) => goBackOrToPosta(context, saved));
}
