// Gli id nelle rotte: un id con `/`, `?`, `#` o `%` (IMAP: cartelle e messaggi senza Message-ID) apre la sua pagina.
import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:postino/app/posta/posta_routes.dart';
import 'package:postino/app/route_paths.dart';
import 'package:postino/core/domain/account.dart';
import 'package:postino/core/domain/message.dart';
import 'package:postino/core/domain/notification_target.dart';
import 'package:postino/features/composizione/presentation/composer_view.dart';
import 'package:postino/features/impostazioni/presentation/auto_labels_view.dart';
import 'package:postino/features/impostazioni/presentation/notification_labels_view.dart';
import 'package:postino/features/posta/presentation/conversation_view.dart';
import 'package:postino/i18n/strings.g.dart';
import 'package:postino/main.dart';
import 'package:routefly/routefly.dart';

import '../../support/fake_mail_provider.dart';
import '../../support/harness.dart';
import 'notification_steps.dart';

const _account = 'imap:a/b?c#d%2Fe@example.com';
const _ids = ['Spam/1700000000/42', 'cartella:Lavoro/Progetti/7/1', '<a%2Fb?c#d/e@example.com>', '50%'];

void main() {
  late Harness h;

  Future<void> start(WidgetTester tester) async {
    tester.view
      ..physicalSize = const Size(390, 844)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    h = await Harness.create();
    final imap = await h.addAccount(_account, provider: ProviderKind.imap);
    for (final (i, id) in _ids.indexed) {
      imap.deliver(
        msg('m$i', subject: 'Oggetto $i', conversationId: id, labelIds: [i == 0 ? spamLabelId : inboxLabelId]),
      );
    }
    LocaleSettings.setLocaleSync(AppLocale.it);
    await tester.pumpWidget(TranslationProvider(child: const PostinoApp()));
    // Routefly keeps the last navigation in statics.
    unawaited(Routefly.navigate(routePaths.posta.path));
    await tester.pumpAndSettle();
  }

  for (final id in _ids) {
    testWidgets('the tapped notification of «$id» opens its Conversazione; Indietro comes back', (tester) async {
      await start(tester);
      h.notifications.tap(ConversationTarget((accountId: _account, conversationId: id)));
      await tester.pumpAndSettle();

      expect(find.textContaining('Not found'), findsNothing);
      final view = tester.widget<ConversationView>(find.byType(ConversationView));
      expect((view.accountId, view.conversationId), (_account, id));

      await tapBack(tester);
      expect(find.byType(ConversationView), findsNothing);
    });

    testWidgets('the Bozza «$id» opens its composer', (tester) async {
      await start(tester);
      openDraft(_account, id, from: id);
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));

      final view = tester.widget<ComposerView>(find.byType(ComposerView));
      expect((view.accountId, view.messageId, view.origin), (_account, id, id));
    });
  }

  testWidgets("an Account's inbox and its settings pages open with its id", (tester) async {
    await start(tester);
    h.notifications.tap(const AccountTarget(_account));
    await tester.pumpAndSettle();
    expect(find.textContaining('Not found'), findsNothing);
    expect(find.text('Oggetto 1'), findsOneWidget);

    unawaited(Routefly.push<void>(notificationSettingsPath(_account)));
    await tester.pumpAndSettle();
    expect(tester.widget<NotificationLabelsView>(find.byType(NotificationLabelsView)).accountId, _account);

    unawaited(Routefly.push<void>(autoLabelsPath(_account)));
    await tester.pumpAndSettle();
    expect(tester.widget<AutoLabelsView>(find.byType(AutoLabelsView)).accountId, _account);
  });
}
