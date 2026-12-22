import 'package:flutter/widgets.dart';
import 'package:routefly/routefly.dart';

import '../features/posta/presentation/conflicts_screen.dart';
import 'impostazioni/impostazioni_page.dart' show goBackOrToPosta;

/// `/conflitti`: the open Conflitti, of the Account given as the route's argument or of every one, pushed over the
/// Posta views; back pops to them.
class ConflictsPage extends StatelessWidget {
  // ignore: use_primary_constructors, routefly legge il nome del widget dal testo della classe
  const ConflictsPage({super.key});

  @override
  Widget build(BuildContext context) => ConflictsScreen(
    accountId: switch (Routefly.query.arguments) {
      final String id => id,
      _ => null,
    },
    onBack: () => goBackOrToPosta(context),
  );
}
