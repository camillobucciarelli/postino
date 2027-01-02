import 'package:flutter/widgets.dart';
import 'package:routefly/routefly.dart';

import '../features/posta/presentation/triage_screen.dart';
import 'impostazioni/impostazioni_page.dart' show goBackOrToPosta;
import 'impostazioni/rule_over.dart';
import 'posta/conversation_over.dart';
import 'posta/open_composer.dart';
import 'posta/report_problem_over.dart';

/// `/smistamento`: the Sessione di smistamento (#442), pushed over the view it was started from; back pops to it. Its
/// argument is the Account; null: the Posta unificata.
class TriagePage extends StatefulWidget {
  // ignore: use_primary_constructors, routefly legge il nome del widget dal testo della classe
  const TriagePage({super.key});

  @override
  State<TriagePage> createState() => _TriagePageState();
}

class _TriagePageState() extends State<TriagePage> {
  // Read once, as in SectionPage: a later rebuild may find another route's arguments.
  final String? _accountId = switch (Routefly.query.arguments) {
    final String id => id,
    _ => null,
  };

  @override
  Widget build(BuildContext context) => TriageScreen(
    accountId: _accountId,
    onExit: () => goBackOrToPosta(context),
    onOpenConversation: (accountId, conversationId) => openConversationOver(context, accountId, conversationId),
    onOpenDraft: (accountId, messageId, {from}) =>
        openComposer(context, accountId, messageId, from: from, inSession: true),
    onOpenRuleForm: (accountId, content, {required waiting, required onSaving}) =>
        openRuleOver(context, accountId, content, waiting: waiting, onSaving: onSaving),
    onReportProblem: () => reportProblemOver(context, inSession: true),
  );
}
