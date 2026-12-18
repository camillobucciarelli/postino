// Cold start from the notification of a message in Spam (#413): its own file, so routefly's statics are fresh.
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:postino/core/data/sync_engine.dart';
import 'package:postino/core/domain/message.dart';
import 'package:postino/core/domain/notification_target.dart';
import 'package:postino/i18n/strings.g.dart';
import 'package:postino/main.dart';

import '../../support/fake_mail_provider.dart';
import '../../support/harness.dart';
import 'notification_steps.dart';

void main() {
  testWidgets('its Conversazione opens with the message, over the Spam of its Account', (tester) async {
    tester.view
      ..physicalSize = const Size(390, 844)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final h = await Harness.create();
    (await h.addAccount(notifiedAccount)).deliver(msg('s', subject: 'Sospetta', labelIds: const [spamLabelId]));
    await getIt<SyncEngine>().syncAll();
    // The fake's initial sync brings it, as IMAP does.
    LocaleSettings.setLocaleSync(AppLocale.it);
    await tester.pumpWidget(
      TranslationProvider(
        child: const PostinoApp(launch: ConversationTarget((accountId: notifiedAccount, conversationId: 't-s'))),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Sospetta'), findsWidgets);
    await tapBack(tester);
    expect(find.text('Spam'), findsWidgets);
  });
}
