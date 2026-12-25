// ignore_for_file: file_names
import 'package:flutter/widgets.dart';
import 'package:routefly/routefly.dart';

import '../../../features/impostazioni/presentation/rule_write.dart';
import '../../../features/impostazioni/presentation/rules_view.dart';
import '../../posta/route_query.dart';
import '../../route_paths.dart';
import '../impostazioni_page.dart';

/// `/impostazioni/<account>/regole`: Impostazioni › Account › Regole.
class RulesPage extends StatelessWidget {
  // ignore: use_primary_constructors, routefly legge il nome del widget dal testo della classe
  const RulesPage({super.key});

  @override
  Widget build(BuildContext context) {
    final accountId = Routefly.query.param('accountId');
    return RulesView(
      accountId: accountId,
      onBack: () => goBackOrToPosta(context),
      onOpenRule: (rule) => Routefly.push<RuleWrite?>(rulePath(accountId, rule?.id)),
    );
  }
}
