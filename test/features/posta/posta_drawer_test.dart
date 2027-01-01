// Which item of the drawer is the open one, and each Account as a group (#311): its Posta in arrivo, Bozze, Inviata,
// Cestino and Etichette (the user's folders included, never a system one), in Posta unificata too, open or closed
// as last left on this device; an Etichetta opens with its Account.
// ignore_for_file: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:postino/app/posta/posta_routes.dart';
import 'package:postino/app/route_paths.dart';
import 'package:postino/core/data/postino_database.dart';
import 'package:postino/core/data/sync_engine.dart';
import 'package:postino/core/domain/account.dart';
import 'package:postino/core/domain/inbox_repository.dart';
import 'package:postino/core/domain/message.dart';
import 'package:postino/core/domain/settings_repository.dart';
import 'package:postino/design_system/design_system.dart';
import 'package:postino/features/posta/presentation/posta_drawer.dart';
import 'package:postino/i18n/strings.g.dart';
import 'package:postino/main.dart';

import '../../support/fake_mail_provider.dart';
import '../../support/harness.dart';

const _folder = 'cartella:Lavoro/Progetti';

/// Two Accounts: a1 (IMAP) with a folder, a system folder stored by a creation and a label, a2 with a label. Gives back
/// the Provider of a2.
Future<FakeMailProvider> _setUp(WidgetTester tester) async {
  tester.view
    ..physicalSize = const Size(400, 1600)
    ..devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final h = await Harness.create();
  await h.addAccount('a1', provider: ProviderKind.imap);
  final a2 = await h.addAccount('a2');
  await h.addAccount('a3', provider: ProviderKind.microsoft);
  final labels = getIt<PostinoDatabase>().labelsDao;
  await labels.upsert('a1', const Label(id: _folder, name: 'Lavoro/Progetti', kind: LabelKind.cartella));
  await labels.upsert('a1', const Label(id: sentLabelId, name: 'Sent', kind: LabelKind.cartella));
  await labels.upsert('a1', const Label(id: 'Label_1', name: 'Fatture', kind: LabelKind.etichetta));
  await labels.upsert('a2', const Label(id: 'Label_2', name: 'Bonifici', kind: LabelKind.etichetta));
  LocaleSettings.setLocaleSync(AppLocale.it);
  return a2;
}

Future<void> _pump(
  WidgetTester tester, {
  String? accountId,
  String? labelId,
  void Function(String, String)? onOpenLabel,
}) async {
  await tester.pumpWidget(
    TranslationProvider(
      child: MaterialApp(
        theme: PostinoTheme.light(),
        home: Scaffold(
          body: PostaDrawer(
            key: UniqueKey(),
            accountId: accountId,
            labelId: labelId,
            onOpenUnified: () {},
            onOpenAccount: (_) {},
            onOpenLabel: onOpenLabel ?? (_, _) {},
          ),
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

/// The keys of the active items, children included.
Set<String> _active(WidgetTester tester) => {
  for (final section in tester.widget<PostinoNavigationDrawer>(find.byType(PostinoNavigationDrawer)).sections)
    for (final item in section.items)
      for (final i in [item, ...?item.children])
        if (i.active) (i.key! as ValueKey<String>).value,
};

/// The keys of the items marked unread, children included.
Set<String> _unread(WidgetTester tester) => {
  for (final section in tester.widget<PostinoNavigationDrawer>(find.byType(PostinoNavigationDrawer)).sections)
    for (final item in section.items)
      for (final i in [item, ...?item.children])
        if (i.unreadLabel != null) (i.key! as ValueKey<String>).value,
};

Finder _account(String id) => find.byKey(ValueKey('account-$id'));

void main() {
  testWidgets('Posta unificata: only its own item is open', (tester) async {
    await _setUp(tester);
    await _pump(tester);
    expect(_active(tester), {'drawer-posta-unificata'});
  });

  testWidgets('an Account\'s inbox: its Posta in arrivo only', (tester) async {
    await _setUp(tester);
    await _pump(tester, accountId: 'a1');
    expect(_active(tester), {'inbox-a1'});
  });

  testWidgets('the Bozze, Inviata or Cestino of an Account: its item only', (tester) async {
    await _setUp(tester);
    for (final id in [draftLabelId, sentLabelId, trashLabelId]) {
      await _pump(tester, accountId: 'a2', labelId: id);
      expect(_active(tester), {'label-a2-$id'});
    }
  });

  testWidgets(
    'every Account, in Posta unificata too, lists its folders and labels and its Cestino, never a system folder',
    (tester) async {
      await _setUp(tester);
      await _pump(tester);
      expect(find.text('a1@example.com'), findsOneWidget);
      expect(find.text('Cestino'), findsNWidgets(3));
      expect(find.text('Lavoro/Progetti'), findsOneWidget);
      expect(find.text('Fatture'), findsOneWidget);
      expect(find.text('Bonifici'), findsOneWidget);
      expect(find.text('Sent'), findsNothing);
      // Elsewhere (picker, Etichettatura automatica) the folders stay out, as before.
      final names = await tester.runAsync(() => getIt<InboxRepository>().watchLabels('a1').first);
      expect(names!.map((l) => l.name), ['Fatture']);
    },
  );

  testWidgets('a Microsoft Account has its Cestino as the others (#318)', (tester) async {
    await _setUp(tester);
    await _pump(tester);
    expect(find.byKey(const ValueKey('label-a1-TRASH')), findsOneWidget);
    expect(find.byKey(const ValueKey('label-a3-TRASH')), findsOneWidget);
    expect(find.byKey(const ValueKey('label-a3-SENT')), findsOneWidget);
  });

  testWidgets('an unread message marks its Posta in arrivo, with Posta unificata, or its Etichetta', (tester) async {
    final a2 = await _setUp(tester);
    a2.labels.add(const Label(id: 'Label_2', name: 'Bonifici', kind: LabelKind.etichetta));
    a2.deliver(msg('m1', labelIds: const ['Label_2']));
    await getIt<SyncEngine>().syncAll();
    await _pump(tester);
    expect(_unread(tester), {'label-a2-Label_2'}, reason: 'out of the posta in arrivo');

    a2.deliver(msg('m2'));
    await getIt<SyncEngine>().syncAll();
    await tester.pumpAndSettle();
    expect(_unread(tester), {'drawer-posta-unificata', 'inbox-a2', 'label-a2-Label_2'});
  });

  testWidgets('Bozze, Inviati, Posticipati and Cestino are never marked unread', (tester) async {
    final a2 = await _setUp(tester);
    for (final id in [draftLabelId, sentLabelId, snoozedLabelId, trashLabelId]) {
      a2.deliver(msg('m-$id', labelIds: [id]));
    }
    await getIt<SyncEngine>().syncAll();
    await _pump(tester);
    final stored = await tester.runAsync(() => getIt<InboxRepository>().watchUnreadFolders().first);
    expect(
      stored,
      containsAll([
        for (final id in [draftLabelId, sentLabelId, snoozedLabelId, trashLabelId]) ('a2', id),
      ]),
    );
    expect(_unread(tester), isEmpty);
  });

  testWidgets('a folder opens with its Account, its id one segment of the path', (tester) async {
    await _setUp(tester);
    final opened = <(String, String)>[];
    await _pump(tester, onOpenLabel: (a, l) => opened.add((a, l)));
    await tester.tap(find.text('Lavoro/Progetti'));
    expect(opened, [('a1', _folder)]);
    expect(PostaRoute.parse(Uri.parse(labelPath('a1', _folder)), isLayout: false).labelId, _folder);
  });

  testWidgets('closed for one Account stays closed for it on this device, the other open', (tester) async {
    await _setUp(tester);
    await _pump(tester);
    await tester.tap(_account('a1'));
    await tester.pumpAndSettle();
    expect(find.text('Lavoro/Progetti'), findsNothing);
    expect(find.text('Bonifici'), findsOneWidget);
    expect(await tester.runAsync(() => getIt<SettingsRepository>().collapsedAccounts()), {'a1'});

    await _pump(tester, accountId: 'a2');
    expect(find.text('Lavoro/Progetti'), findsNothing);
    expect(find.text('Bonifici'), findsOneWidget);
  });

  testWidgets('two quick taps on an Account both count: open again, nothing stored closed', (tester) async {
    await _setUp(tester);
    await _pump(tester);
    await tester.tap(_account('a1'));
    await tester.pump();
    await tester.tap(_account('a1'));
    await tester.pumpAndSettle();
    expect(find.text('Lavoro/Progetti'), findsOneWidget);
    expect(await tester.runAsync(() => getIt<SettingsRepository>().collapsedAccounts()), isEmpty);
  });

  testWidgets('a stored value that is not a list leaves every Account open', (tester) async {
    await _setUp(tester);
    await tester.runAsync(() => getIt<PostinoDatabase>().deviceSettingsDao.write('drawer_collapsed_accounts', 'x'));
    await _pump(tester);
    expect(_account('a1'), findsOneWidget);
    expect(find.text('Lavoro/Progetti'), findsOneWidget);
  });

  testWidgets('the Account row reads «Account <address>» and says whether it is expanded', (tester) async {
    final semantics = tester.ensureSemantics();
    await _setUp(tester);
    await _pump(tester);
    expect(
      tester.getSemantics(_account('a1')),
      matchesSemantics(
        label: 'Account a1@example.com',
        isButton: true,
        hasSelectedState: true,
        hasExpandedState: true,
        isExpanded: true,
        hasTapAction: true,
      ),
    );
    semantics.dispose();
  });
}
