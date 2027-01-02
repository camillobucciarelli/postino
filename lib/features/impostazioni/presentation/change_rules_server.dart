import 'package:flutter/widgets.dart';
import 'package:get_it/get_it.dart';

import '../../../core/domain/rules/rules_repository.dart';
import 'rules_server_dialog.dart';

/// Asks where the service for the Regole of [accountId] is and keeps it; whether it changed.
Future<bool> changeRulesServer(BuildContext context, String accountId) async {
  final repository = GetIt.I<RulesRepository>();
  final current = await repository.watchServer(accountId).first;
  if (!context.mounted) return false;
  final choice = await askRulesServer(context, current);
  if (choice == null || choice.server == current) return false;
  await repository.setServer(accountId, choice.server);
  return true;
}
