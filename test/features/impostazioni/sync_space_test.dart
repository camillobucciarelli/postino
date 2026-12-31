// «Sincronizza su…» (#124, ADR 0026): the entry, the chooser, connecting and changing the Spazio di sincronizzazione,
// from mouse and keyboard.

import 'dart:async';

// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/intl.dart';
import 'package:postino/core/data/mail_store.dart';
import 'package:postino/core/domain/account.dart';
import 'package:postino/core/domain/result.dart';
import 'package:postino/core/domain/settings_backend.dart';
import 'package:postino/core/domain/settings_repository.dart';
import 'package:postino/core/domain/settings_sync_control.dart';
import 'package:postino/core/domain/sync_space.dart';
import 'package:postino/design_system/design_system.dart';
import 'package:postino/i18n/strings.g.dart';
import 'package:postino/main.dart';
import 'package:routefly/routefly.dart';

import '../../support/fake_settings_backend.dart';
import '../../support/harness.dart';

final _entry = find.byKey(const ValueKey('settings-sync-space'));

const _ada = SyncSpace(SyncService.drive, 'ada@gmail.com');
const _bob = SyncSpace(SyncService.drive, 'bob@gmail.com');

/// The Impostazioni of a device with one Account, on iCloud: no Gmail.
Future<Harness> _start(WidgetTester tester) async {
  tester.view
    ..physicalSize = const Size(1200, 900)
    ..devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final h = await Harness.create();
  await h.addAccount('a1', provider: ProviderKind.icloud);
  LocaleSettings.setLocaleSync(AppLocale.it);
  await tester.pumpWidget(TranslationProvider(child: const PostinoApp()));
  unawaited(Routefly.navigate(routePaths.posta.path));
  await tester.pumpAndSettle();
  await tester.tap(find.byKey(const ValueKey('drawer-impostazioni')));
  await tester.pumpAndSettle();
  return h;
}

Future<void> _choose(WidgetTester tester, String key) async {
  await tester.tap(_entry);
  await tester.pumpAndSettle();
  await tester.tap(find.byKey(ValueKey(key)));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('it shows Nessuno, and says where the Impostazioni go', (tester) async {
    await _start(tester);
    expect(find.text('Sincronizza su…'), findsOneWidget);
    expect(find.descendant(of: _entry, matching: find.text('Nessuno')), findsOneWidget);
    expect(find.textContaining('nello spazio cloud che scegli'), findsOneWidget);
  });

  testWidgets('without a Gmail Account, Google Drive connects with any Google account and remembers it', (
    tester,
  ) async {
    final h = await _start(tester);
    await _choose(tester, 'sync-drive');

    expect(h.consent.drives, 1);
    expect(await getIt<SettingsRepository>().syncSpace(), _ada);
    expect(find.descendant(of: _entry, matching: find.text('Google Drive · ada@gmail.com')), findsOneWidget);
    expect(find.byKey(const ValueKey('sync-error')), findsNothing);
    // Not an Account.
    expect(find.byKey(const ValueKey('settings-account-gmail:ada@gmail.com')), findsNothing);
  });

  testWidgets('while Google answers it shows the progress', (tester) async {
    final h = await _start(tester);
    final gate = Completer<void>();
    h.consent.gate = gate.future;
    await tester.tap(_entry);
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('sync-drive')));
    await tester.pump();
    await tester.pump();
    expect(find.byKey(const ValueKey('sync-busy')), findsOneWidget);
    gate.complete();
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('sync-busy')), findsNothing);
  });

  for (final reduced in [false, true]) {
    testWidgets(
      'the progress opens, then fades into the error${reduced ? ', at once with reduced motion' : ''} (#283)',
      (tester) async {
        if (reduced) {
          tester.platformDispatcher.accessibilityFeaturesTestValue = const FakeAccessibilityFeatures(
            disableAnimations: true,
          );
          addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
        }
        final h = await _start(tester);
        final gate = Completer<void>();
        h.consent
          ..gate = gate.future
          ..failure = const DriveScopeFailure();
        await tester.tap(_entry);
        await tester.pumpAndSettle();
        final busy = find.byKey(const ValueKey('sync-busy'));
        final error = find.byKey(const ValueKey('sync-error'));
        await tester.tap(find.byKey(const ValueKey('sync-drive')));
        for (var i = 0; i < 10 && busy.evaluate().isEmpty; i++) {
          await tester.pump();
        }
        await tester.pump(PostinoMotion.snackbar ~/ 2);
        final reveal = find.ancestor(of: busy, matching: find.byType(PostinoSizeFade));
        final full = tester.getSize(busy).height + PostinoSpacing.s2;
        expect(tester.getSize(reveal).height, reduced ? full : inExclusiveRange(0, full));

        gate.complete();
        for (var i = 0; i < 10 && error.evaluate().isEmpty; i++) {
          await tester.pump();
        }
        await tester.pump(PostinoMotion.snackbar ~/ 2);
        expect(busy, reduced ? findsNothing : findsOneWidget, reason: 'the progress fades out under the error');
        expect(error, findsOneWidget);
        await tester.pumpAndSettle();
        expect(busy, findsNothing);
        expect(error, findsOneWidget);
      },
    );
  }

  testWidgets('a denial leaves Nessuno and says so', (tester) async {
    final h = await _start(tester);
    h.consent.failure = const DriveScopeFailure();
    await _choose(tester, 'sync-drive');
    expect(await getIt<SettingsRepository>().syncSpace(), isNull);
    expect(find.descendant(of: _entry, matching: find.text('Nessuno')), findsOneWidget);
    expect(find.textContaining('Google non ha concesso'), findsOneWidget);
  });

  testWidgets('closing the Google page is not an error', (tester) async {
    final h = await _start(tester);
    h.consent.failure = const CancelledFailure();
    await _choose(tester, 'sync-drive');
    expect(find.byKey(const ValueKey('sync-error')), findsNothing);
    expect(await getIt<SettingsRepository>().syncSpace(), isNull);
  });

  testWidgets('Google Drive again with another account asks first: Annulla keeps the space, then it changes', (
    tester,
  ) async {
    final h = await _start(tester);
    await _choose(tester, 'sync-drive');
    h.consent.address = 'bob@gmail.com';

    await _choose(tester, 'sync-drive');
    expect(find.text('Cambiare spazio di sincronizzazione?'), findsOneWidget);
    expect(find.textContaining('da Google Drive · ada@gmail.com a Google Drive · bob@gmail.com'), findsOneWidget);
    await tester.tap(find.text('Annulla'));
    await tester.pumpAndSettle();
    expect(await getIt<SettingsRepository>().syncSpace(), _ada);
    expect(find.byKey(const ValueKey('sync-error')), findsNothing);

    await _choose(tester, 'sync-drive');
    await tester.tap(find.text('Cambia spazio'));
    await tester.pumpAndSettle();
    expect(await getIt<SettingsRepository>().syncSpace(), _bob);
    expect(find.descendant(of: _entry, matching: find.text('Google Drive · bob@gmail.com')), findsOneWidget);
  });

  testWidgets('Nessuno disconnects without asking Google; a keychain that refuses says so and keeps it', (
    tester,
  ) async {
    final h = await _start(tester);
    await _choose(tester, 'sync-drive');

    h.keychain.deleteFailure = Exception('locked');
    await _choose(tester, 'sync-none');
    expect(find.textContaining('Non è stato possibile scollegare'), findsOneWidget);
    expect(await getIt<SettingsRepository>().syncSpace(), _ada);

    h.keychain.deleteFailure = null;
    await _choose(tester, 'sync-none');
    expect(await getIt<SettingsRepository>().syncSpace(), isNull);
    expect(h.keychain.values.keys, isNot(contains('oauth:${_ada.id}')));
    expect(h.consent.drives, 1);
    expect(find.descendant(of: _entry, matching: find.text('Nessuno')), findsOneWidget);
    expect(find.byKey(const ValueKey('sync-error')), findsNothing);
  });

  testWidgets('from the keyboard: Enter opens, the ticked row has the focus, Enter picks, Esc closes', (tester) async {
    await _start(tester);
    // Focus order of the screen: the back arrow, the Impostazioni del dispositivo, «Rimuovi» of the Account,
    // «Aggiungi Account», then the entry.
    for (var i = 0; i < 5; i++) {
      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
    }
    await tester.pump();
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('sync-none')), findsOneWidget);

    // Esc closes it, the focus goes back to the entry.
    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('sync-none')), findsNothing);
    expect(find.text('Sincronizza su…'), findsOneWidget);

    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await tester.pumpAndSettle();
    // Nessuno is ticked, so it has the focus; the services are before it.
    await tester.sendKeyDownEvent(LogicalKeyboardKey.shiftLeft);
    await tester.sendKeyEvent(LogicalKeyboardKey.tab);
    await tester.sendKeyEvent(LogicalKeyboardKey.tab);
    await tester.sendKeyEvent(LogicalKeyboardKey.tab);
    await tester.sendKeyUpEvent(LogicalKeyboardKey.shiftLeft);
    await tester.pump();
    await tester.sendKeyEvent(LogicalKeyboardKey.space);
    await tester.pumpAndSettle();
    expect(await getIt<SettingsRepository>().syncSpace(), _ada);
  });

  testWidgets('the screen reader hears a button with the entry and its current choice', (tester) async {
    final semantics = tester.ensureSemantics();
    await _start(tester);
    expect(
      tester.getSemantics(_entry),
      matchesSemantics(
        label: 'Sincronizza su…\nNessuno',
        isButton: true,
        isFocusable: true,
        hasTapAction: true,
        hasFocusAction: true,
      ),
    );
    await tester.tap(_entry);
    await tester.pumpAndSettle();
    expect(find.bySemanticsLabel('Sincronizza su'), findsWidgets);
    // One choice out of many: read as a radio group, the current one checked.
    expect(
      tester.getSemantics(find.byKey(const ValueKey('sync-none'))),
      isSemantics(
        label: 'Nessuno\nLe Impostazioni restano su questo dispositivo',
        isInMutuallyExclusiveGroup: true,
        hasCheckedState: true,
        isChecked: true,
      ),
    );
    expect(
      tester.getSemantics(find.byKey(const ValueKey('sync-drive'))),
      isSemantics(
        label: 'Google Drive\nIn una cartella nascosta',
        hint: 'Si apre nel browser',
        isInMutuallyExclusiveGroup: true,
        hasCheckedState: true,
        isChecked: false,
      ),
    );
    semantics.dispose();
  });

  group('Dropbox (#461)', () {
    const space = SyncSpace(SyncService.dropbox, 'ada@dropbox.example');
    final row = find.byKey(const ValueKey('sync-dropbox'));

    testWidgets('it connects like Drive, and every text names it', (tester) async {
      final h = await _start(tester);
      final gate = Completer<void>();
      h.dropbox.gate = gate.future;
      await tester.tap(_entry);
      await tester.pumpAndSettle();
      await tester.tap(row);
      await tester.pump(const Duration(milliseconds: 500));
      await tester.pump(const Duration(milliseconds: 500));
      expect(find.text('Accesso a Dropbox in corso…'), findsOneWidget);
      gate.complete();
      await tester.pumpAndSettle();
      expect(await getIt<SettingsRepository>().syncSpace(), space);
      expect(find.descendant(of: _entry, matching: find.text('Dropbox · ada@dropbox.example')), findsOneWidget);
      expect(find.textContaining('nella cartella di Postino nel tuo Dropbox'), findsOneWidget);
      expect(find.textContaining('Drive'), findsNothing);
      expect(h.consent.runs, 0);
    });

    testWidgets('the ticked row shows the account; picked again it lets the user pick another', (tester) async {
      final h = await _start(tester);
      await _choose(tester, 'sync-dropbox');
      await tester.tap(_entry);
      await tester.pumpAndSettle();
      expect(find.descendant(of: row, matching: find.text('ada@dropbox.example')), findsOneWidget);
      expect(find.descendant(of: row, matching: find.text('Ricollega o cambia account')), findsOneWidget);
      await tester.tap(row);
      await tester.pumpAndSettle();
      expect(h.dropbox.runs, [false, true]);
    });

    testWidgets('from Drive it asks first, then the old token goes', (tester) async {
      final h = await _start(tester);
      await _choose(tester, 'sync-drive');
      await _choose(tester, 'sync-dropbox');
      expect(find.textContaining('da Google Drive · ada@gmail.com a Dropbox · ada@dropbox.example'), findsOneWidget);
      await tester.tap(find.text('Cambia spazio'));
      await tester.pumpAndSettle();
      expect(await getIt<SettingsRepository>().syncSpace(), space);
      expect(h.keychain.values.keys, isNot(contains('oauth:${_ada.id}')));
    });

    testWidgets('without an App key the chooser has no Dropbox', (tester) async {
      final h = await _start(tester);
      h.dropbox.available = false;
      await tester.tap(_entry);
      await tester.pumpAndSettle();
      expect(row, findsNothing);
      expect(find.byKey(const ValueKey('sync-drive')), findsOneWidget);
    });

    for (final (failure, message) in const [
      (UnexpectedFailure('x'), 'Non è stato possibile collegare Dropbox. Riprova.'),
      (RateLimitFailure(), 'Dropbox ha ricevuto troppe richieste. Riprova tra poco.'),
      (OfflineFailure(), 'Dropbox non risponde. Controlla la rete, poi riprova.'),
    ]) {
      testWidgets('a consent that fails with $failure asks the user to try again', (tester) async {
        final h = await _start(tester);
        h.dropbox.failure = failure;
        await _choose(tester, 'sync-dropbox');
        expect(find.text(message), findsOneWidget);
      });
    }

    for (final (failure, message) in const [
      (SpaceFullFailure(), 'Il tuo Dropbox è pieno'),
      (RateLimitFailure(), 'Dropbox ha ricevuto troppe richieste'),
      (SettingsConflictFailure(), 'Un altro dispositivo sta salvando'),
      (OfflineFailure(stalled: true), 'Dropbox non risponde'),
      (IntegrityFailure(), 'non è cifrato o è danneggiato'),
      (AuthFailure(), 'al suo file su Dropbox'),
    ]) {
      testWidgets('$failure has a message of its own', (tester) async {
        await _start(tester);
        getIt.registerSingleton<SettingsBackend>(FakeSettingsBackend()..readFailure = failure, instanceName: space.id);
        await getIt<SettingsRepository>().setSyncSpace(space);
        await tester.pumpAndSettle();
        expect(find.textContaining(message), findsOneWidget);
      });
    }
  });

  group('the last cycle of the sync (#317)', () {
    final error = find.byKey(const ValueKey('settings-sync-error'));
    final done = find.byKey(const ValueKey('settings-sync-done'));
    final retry = find.descendant(of: error, matching: find.text('Riprova'));
    late FakeSettingsBackend file;

    /// The space connected, its file in memory: the choice starts a cycle.
    Future<Harness> synced(WidgetTester tester, {Failure? failure}) async {
      final h = await _start(tester);
      file = FakeSettingsBackend()..readFailure = failure;
      getIt.registerSingleton<SettingsBackend>(file, instanceName: _ada.id);
      await getIt<SettingsRepository>().setSyncSpace(_ada);
      await tester.pumpAndSettle();
      return h;
    }

    const disabled = UnexpectedFailure('Drive: HTTP 403 accessNotConfigured');

    testWidgets('a failed cycle shows its reason, selectable, until «Riprova» goes through', (tester) async {
      await synced(tester, failure: disabled);
      expect(error, findsOneWidget);
      expect(find.descendant(of: error, matching: find.text('Impostazioni non sincronizzate')), findsOneWidget);
      final reason = find.descendant(of: error, matching: find.textContaining('accessNotConfigured'));
      expect(reason, findsOneWidget);
      expect(find.ancestor(of: reason, matching: find.byType(PostinoSelectable)), findsWidgets);
      expect(done, findsNothing);

      file.readFailure = null;
      await tester.tap(retry);
      await tester.pumpAndSettle();
      expect(error, findsNothing);
      expect(find.descendant(of: done, matching: find.textContaining('Impostazioni sincronizzate')), findsOneWidget);
    });

    for (final failure in const [DriveScopeFailure(), AuthFailure()]) {
      testWidgets('a token refused ($failure) asks to connect the space again, no Account; then it syncs', (
        tester,
      ) async {
        final h = await synced(tester, failure: failure);
        final reconnect = find.byKey(const ValueKey('settings-sync-reconnect'));
        expect(error, findsNothing);
        expect((await getIt<MailStore>().accounts()).single.status, AccountStatus.attivo);

        file.readFailure = null;
        await tester.tap(find.descendant(of: reconnect, matching: find.text('Ricollega')));
        await tester.pumpAndSettle();
        expect(h.consent.drives, 1);
        expect(reconnect, findsNothing);
        expect(done, findsOneWidget);
      });
    }

    testWidgets('it says the time of a cycle today, the date of one before', (tester) async {
      final h = await synced(tester);
      final at = h.clock.now().toLocal();
      expect(
        find.descendant(
          of: done,
          matching: find.text('Impostazioni sincronizzate alle ${DateFormat.Hm('it').format(at)}'),
        ),
        findsOneWidget,
      );
      // Two days on, a cycle held in flight redraws it with the last success.
      final gate = file.readGate = Completer<void>();
      h.clock.advance(const Duration(days: 2));
      unawaited(getIt<SettingsSyncControl>().syncNow());
      await tester.pump();
      await tester.pump();
      expect(
        find.descendant(
          of: done,
          matching: find.text('Impostazioni sincronizzate il ${DateFormat.MMMd('it').format(at)}'),
        ),
        findsOneWidget,
      );
      gate.complete();
      await tester.pumpAndSettle();
    });

    testWidgets('a refused consent does not hide the failure of the space still active', (tester) async {
      final h = await synced(tester, failure: disabled);
      h.consent.failure = const DriveScopeFailure();
      await _choose(tester, 'sync-drive');
      expect(find.byKey(const ValueKey('sync-error')), findsOneWidget);
      expect(error, findsOneWidget);
    });

    testWidgets('the screen reader hears the error as it comes, and «Riprova» is a button', (tester) async {
      final semantics = tester.ensureSemantics();
      await synced(tester, failure: disabled);
      expect(
        find.descendant(
          of: error,
          matching: find.byWidgetPredicate((w) => w is Semantics && (w.properties.liveRegion ?? false)),
        ),
        findsOneWidget,
      );
      expect(
        tester.getSemantics(retry),
        isSemantics(label: 'Riprova', isButton: true, isFocusable: true, hasTapAction: true),
      );
      semantics.dispose();
    });

    testWidgets('«Riprova» is reached and pressed from the keyboard', (tester) async {
      await synced(tester, failure: disabled);
      file.readFailure = null;
      bool focused() {
        final c = FocusManager.instance.primaryFocus?.context;
        return c != null &&
            find.ancestor(of: find.byElementPredicate((e) => e == c), matching: error).evaluate().isNotEmpty;
      }

      for (var i = 0; i < 30 && !focused(); i++) {
        await tester.sendKeyEvent(LogicalKeyboardKey.tab);
        await tester.pump();
      }
      expect(focused(), isTrue);
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await tester.pumpAndSettle();
      expect(error, findsNothing);
      expect(done, findsOneWidget);
    });

    testWidgets('coming back to the app runs a cycle', (tester) async {
      await synced(tester);
      final before = file.reads;
      tester.binding
        ..handleAppLifecycleStateChanged(AppLifecycleState.inactive)
        ..handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await tester.pumpAndSettle();
      expect(file.reads, before + 1);
    });
  });
}
