// When the panel of the compositore hides the pages, or must leave them free (#425): what arrives under it is not read,
// what opens from outside shows, and the Sessione di smistamento keeps its commands.
import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get_it/get_it.dart';
import 'package:postino/core/domain/mail_sync.dart';

import '../../support/fake_mail_provider.dart';
import '../../support/panel_steps.dart';

const _narrow = Size(800, 800);

/// A second message of «Cena» arrives.
Future<void> _arrives(WidgetTester tester) async {
  gmail.deliver(
    msg(
      'm2',
      conversationId: 't',
      from: 'bruno@example.com',
      to: ['a1@example.com'],
      subject: 'Cena',
      date: h.clock.now(),
    ),
  );
  unawaited(GetIt.I<MailSync>().syncAll());
  await settle(tester);
  await settle(tester);
}

void main() {
  group('a message that arrives in the Conversazione behind', () {
    onMac('the panel beside it is read', (tester) async {
      await start(tester);
      await reply(tester);
      await _arrives(tester);
      expect(gmail.message('m2').isRead, isTrue);
      expect(h.notifications.visibleMessages, isEmpty);
    });

    for (final (how, size, hide, show) in [
      ('the enlarged panel', wide, 'Ingrandisci', 'Ripristina'),
      ('the panel of a narrow window', _narrow, null, 'Riduci'),
    ]) {
      onMac('$how stays unread and is notified, until it is back on screen', (tester) async {
        await start(tester, size: size);
        await reply(tester);
        if (hide != null) await tapOn(tester, command(hide));
        await _arrives(tester);
        expect(gmail.message('m2').isRead, isFalse);
        expect(h.notifications.visibleMessages, {'m2'});

        await tapOn(tester, command(show));
        await settle(tester);
        expect(gmail.message('m2').isRead, isTrue);
        expect(h.notifications.visibleMessages, isEmpty);
      });
    }
  });
}
