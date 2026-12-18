// ignore_for_file: file_names
import 'package:flutter/widgets.dart';
import 'package:routefly/routefly.dart';

import '../../../route_paths.dart';
import '../../posta_views.dart';
import '../../route_query.dart';

/// Route of a Conversazione: PostaLayout draws it, beside or over its list, from the URI.
class ConversationPage extends StatelessWidget {
  // ignore: use_primary_constructors, routefly legge il nome del widget dal testo della classe
  const ConversationPage({super.key});

  @override
  Widget build(BuildContext context) => postaConversationView(
    Routefly.query.param('accountId'),
    Routefly.query.param('conversationId'),
    onBack: () => Routefly.navigate(accountPath(Routefly.query.param('accountId'))),
    onOpenDraft: (id) => Routefly.navigate(draftPath(Routefly.query.param('accountId'), id)),
  );
}
