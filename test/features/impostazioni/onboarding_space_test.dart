// «Uso già Postino» and the active Spazio di sincronizzazione in the onboarding (#459, ADR 0026): the steps, what each
// way out leaves, the focus, the keys and the screen reader.
import 'dart:async';

// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:postino/core/data/account_settings_json.dart';
import 'package:postino/core/data/mail_store.dart';
import 'package:postino/core/data/postino_database.dart';
import 'package:postino/core/data/s3/s3_probe.dart';
import 'package:postino/core/data/settings_sync.dart';
import 'package:postino/core/data/sync/sync_key.dart';
import 'package:postino/core/data/sync/sync_key_store.dart';
import 'package:postino/core/data/sync/sync_resume_service.dart';
import 'package:postino/core/data/sync/sync_space_activation.dart';
import 'package:postino/core/domain/account.dart';
import 'package:postino/core/domain/accounts_repository.dart';
import 'package:postino/core/domain/result.dart';
import 'package:postino/core/domain/settings_backend.dart';
import 'package:postino/core/domain/settings_repository.dart';
import 'package:postino/core/domain/space_consent.dart';
import 'package:postino/core/domain/sync_resume_repository.dart';
import 'package:postino/core/domain/sync_space.dart';
import 'package:postino/design_system/design_system.dart';
import 'package:postino/i18n/strings.g.dart';
import 'package:postino/main.dart';

import '../../support/fake_s3.dart';
import '../../support/fake_settings_backend.dart';
import '../../support/harness.dart';

const _ada = SyncSpace(SyncService.drive, 'ada@gmail.com');
const _bob = Account(
  id: 'icloud:bob@icloud.com',
  address: 'bob@icloud.com',
  provider: ProviderKind.icloud,
  color: 2,
  position: 0,
);

final _resume = find.text('Uso già Postino');
final _drive = find.byKey(const ValueKey('sync-drive'));
final _dropbox = find.byKey(const ValueKey('sync-dropbox'));
final _s3Row = find.byKey(const ValueKey('sync-s3'));
final _another = find.byKey(const ValueKey('onboarding-another-account'));
final _back = find.byKey(const ValueKey('onboarding-back'));
final _entry = find.byKey(const ValueKey('pairing-entry'));
final _active = find.text('Sincronizzazione: Google Drive · ada@gmail.com');

late FakeSettingsBackend _file;

/// The file another device wrote, with [_bob] in it or no Account at all.
String _sealed({bool account = true, String provider = 'icloud'}) => sealedWith({
  'schemaVersion': 3,
  'entries': {
    if (account)
      accountSettingsKey(_bob.id): {
        'value': {'address': _bob.address, 'provider': provider, 'color': 2, 'position': 0},
        'updatedAt': 1,
        'deviceId': 'other',
        'deleted': false,
      },
  },
});

Future<Harness> _start(
  WidgetTester tester, {
  Size size = const Size(1200, 1000),
  AppLocale locale = AppLocale.it,
}) async {
  tester.view
    ..physicalSize = size
    ..devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final h = await Harness.create();
  _file = FakeSettingsBackend();
  getIt.registerSingleton<SettingsBackend>(_file, instanceName: _ada.id);
  await getIt.unregister<SyncResumeRepository>();
  getIt.registerSingleton<SyncResumeRepository>(
    SyncResumeService(
      getIt<SpaceConsent>(),
      getIt<SyncKeyStore>(),
      getIt<SyncSpaceActivation>(),
      getIt<S3Probe>(),
      getIt<PostinoDatabase>(),
      getIt<http.Client>(),
      h.clock,
      backendFor: (_, _, _, _) => _file,
    ),
  );
  LocaleSettings.setLocaleSync(locale);
  await tester.pumpWidget(TranslationProvider(child: const PostinoApp()));
  await tester.pumpAndSettle();
  return h;
}

Future<void> _tap(WidgetTester tester, Finder f) async {
  await tester.ensureVisible(f);
  await tester.tap(f);
  await tester.pumpAndSettle();
}

Future<void> _connect(WidgetTester tester) async {
  await _tap(tester, _resume);
  await _tap(tester, _drive);
}

Future<void> _type(WidgetTester tester, String code) async {
  await tester.enterText(find.descendant(of: _entry, matching: find.byType(EditableText)), code);
  await _tap(tester, find.byKey(const ValueKey('pairing-entry-confirm')));
}

Future<void> _nothingSaved(Harness h) async {
  expect(await getIt<SettingsRepository>().syncSpace(), isNull);
  expect(h.keychain.values, isEmpty);
  expect(await getIt<SyncKeyStore>().read(), isNull);
  expect(_file.writeAttempts, 0);
}

/// Removes [_bob] here, the last Account.
Future<void> _remove(WidgetTester tester) async {
  unawaited(getIt<AccountsRepository>().remove(_bob.id));
  for (var i = 0; i < 30; i++) {
    await tester.runAsync(pumpEventQueue);
    await tester.pump(const Duration(milliseconds: 16));
  }
}

bool _focused(Finder f) {
  final focus = primaryFocus?.context;
  return focus != null && find.descendant(of: f, matching: find.byWidget(focus.widget)).evaluate().isNotEmpty;
}

void main() {
  testWidgets('connect Drive, pair: the Accounts of the file arrive and the Posta opens', (tester) async {
    final h = await _start(tester);
    _file.file = _sealed();
    await _connect(tester);
    expect(_entry, findsOneWidget);
    await _nothingSaved(h);

    await _type(tester, SyncKey.random().code);
    expect(find.textContaining('Codice non valido'), findsOneWidget);
    await _nothingSaved(h);

    await _type(tester, testSyncKey.code);
    expect(find.text('Posta unificata'), findsOneWidget);
    expect((await getIt<MailStore>().accounts()).map((a) => a.id), [_bob.id]);
    expect(await getIt<SettingsRepository>().syncSpace(), _ada);
    expect(h.consent.runs, 1, reason: 'no mail permission asked');
  });

  testWidgets('leaving the Abbinamento, Google\'s page or the step leaves nothing', (tester) async {
    final h = await _start(tester);
    _file.file = _sealed();
    await _connect(tester);
    await _tap(tester, find.text('Annulla'));
    expect(_drive, findsOneWidget);
    await _nothingSaved(h);

    h.consent.failure = const CancelledFailure();
    await _tap(tester, _drive);
    expect(find.byKey(const ValueKey('sync-error')), findsNothing);
    expect(_drive, findsOneWidget);
    await _tap(tester, _back);
    expect(_resume, findsOneWidget);
    await _nothingSaved(h);
  });

  testWidgets('a step left while Google\'s page is open drops its answer', (tester) async {
    final h = await _start(tester);
    // The key is here already: the answer alone would be enough to resume.
    await getIt<SyncKeyStore>().write(testSyncKey);
    _file.file = _sealed();
    final page = Completer<void>();
    h.consent.gate = page.future;
    await _tap(tester, _resume);
    await tester.tap(_drive);
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.text('Continua nel browser…'), findsOneWidget);
    await tester.tap(_back);
    await tester.pump(const Duration(milliseconds: 500));
    page.complete();
    await tester.pumpAndSettle();
    expect(_resume, findsOneWidget);
    expect(await getIt<SettingsRepository>().syncSpace(), isNull);
    expect(h.keychain.values, isEmpty);
  });

  testWidgets('a code still being checked when the dialog is left saves nothing', (tester) async {
    final h = await _start(tester);
    _file.file = _sealed();
    await _connect(tester);
    final read = _file.readGate = Completer<void>();
    await tester.enterText(find.descendant(of: _entry, matching: find.byType(EditableText)), testSyncKey.code);
    await tester.tap(find.byKey(const ValueKey('pairing-entry-confirm')));
    await tester.pump(const Duration(milliseconds: 500));
    await tester.tap(find.text('Annulla'));
    await tester.pump(const Duration(milliseconds: 500));
    read.complete();
    await tester.pumpAndSettle();
    expect(_drive, findsOneWidget);
    await _nothingSaved(h);
  });

  testWidgets('no file: it says so with the address, offers another account, and creates none', (tester) async {
    final h = await _start(tester);
    await _connect(tester);
    expect(find.text("Qui non c'è nulla"), findsOneWidget);
    expect(find.textContaining('ada@gmail.com'), findsOneWidget);
    await _nothingSaved(h);

    await _tap(tester, _back);
    expect(find.text('Riprendi da un altro dispositivo'), findsOneWidget);
    await _tap(tester, _drive);
    // The right account this time.
    _file.file = _sealed();
    await _tap(tester, find.text('Usa un altro account'));
    expect(_entry, findsOneWidget);
    expect(h.consent.drives, 3);
  });

  for (final (name, text, failure, message) in [
    ('offline', null, const OfflineFailure(), 'Google Drive non risponde'),
    ('in clear', '{"schemaVersion":2,"entries":{}}', null, "Aggiorna Postino sull'altro dispositivo"),
    ('from a newer Postino', '{"postinoEncrypted":99}', null, 'Aggiorna Postino su questo dispositivo'),
    ('damaged', 'x', null, 'il file è danneggiato'),
  ]) {
    testWidgets('a file $name: the reason on the same step, nothing written', (tester) async {
      final h = await _start(tester);
      _file
        ..file = text
        ..readFailure = failure;
      await _connect(tester);
      expect(find.textContaining(message), findsOneWidget);
      expect(_drive, findsOneWidget);
      expect(_file.file, text);
      await _nothingSaved(h);
    });
  }

  testWidgets('a file without Accounts goes back to the welcome, which shows the active space', (tester) async {
    await _start(tester);
    _file.file = _sealed(account: false);
    await _connect(tester);
    await _type(tester, testSyncKey.code);
    expect(_active, findsOneWidget);
    expect(_resume, findsNothing);
    expect(find.text('Collega Gmail'), findsOneWidget);
  });

  testWidgets('the last Account removed: the welcome shows the space and disconnects it, the file stays', (
    tester,
  ) async {
    final h = await _start(tester);
    _file.file = _sealed();
    await _connect(tester);
    await _type(tester, testSyncKey.code);
    await _remove(tester);
    await tester.pumpAndSettle();
    expect(_active, findsOneWidget);
    h.clock.advance(settingsDebounce);
    await tester.pumpAndSettle();
    expect(_file.entries()[accountSettingsKey(_bob.id)], containsPair('deleted', true));

    await _tap(tester, _active);
    expect(find.byKey(const ValueKey('settings-sync-done')), findsOneWidget);
    expect(_focused(_back), isTrue, reason: 'never on «Scollega»');
    final file = _file.file;
    await _tap(tester, find.text('Scollega'));
    expect(_resume, findsOneWidget);
    expect(await getIt<SettingsRepository>().syncSpace(), isNull);
    expect(h.keychain.values.keys, isNot(contains('oauth:${_ada.id}')));
    expect(_file.file, file);

    // The key is still here: without another device to ask, no code is needed.
    await _connect(tester);
    expect(_entry, findsNothing);
    expect(_active, findsOneWidget);
  });

  testWidgets('an Account removed with the space disconnected comes back, and stays on the other devices', (
    tester,
  ) async {
    await _start(tester);
    _file.file = _sealed();
    await _connect(tester);
    await _type(tester, testSyncKey.code);
    await tester.runAsync(pumpEventQueue);
    await getIt<SettingsRepository>().setSyncSpace(null);
    await tester.pumpAndSettle();
    await _remove(tester);
    await tester.pumpAndSettle();

    await _connect(tester);
    await tester.pumpAndSettle();
    expect((await getIt<MailStore>().accounts()).map((a) => a.id), [_bob.id]);
    expect(find.text('Posta unificata'), findsOneWidget);
    expect(_file.entries()[accountSettingsKey(_bob.id)], containsPair('deleted', false));
  });

  testWidgets('an Account only a newer Postino knows is not waited for', (tester) async {
    await _start(tester);
    _file.file = _sealed(provider: 'jmap');
    await _connect(tester);
    await _type(tester, testSyncKey.code);
    expect(_active, findsOneWidget);
  });

  testWidgets('«Ricollega» on Dropbox after another account lets the user pick the right one', (tester) async {
    final h = await _start(tester);
    const space = SyncSpace(SyncService.dropbox, 'ada@dropbox.example');
    getIt.registerSingleton<SettingsBackend>(
      FakeSettingsBackend()..readFailure = const AuthFailure(),
      instanceName: space.id,
    );
    await getIt<SettingsRepository>().setSyncSpace(space);
    await tester.pumpAndSettle();
    await _tap(tester, find.text('Sincronizzazione: Dropbox · ada@dropbox.example'));
    h.dropbox.address = 'eve@dropbox.example';
    await _tap(tester, find.text('Ricollega'));
    expect(find.textContaining('Hai scelto un altro account'), findsOneWidget);
    h.dropbox.address = space.address;
    await _tap(tester, find.text('Ricollega'));
    expect(h.dropbox.runs, [false, true]);
    expect(find.textContaining('Hai scelto un altro account'), findsNothing);
  });

  testWidgets('«Ricollega» with another account is refused: no file of its own, the space stays', (tester) async {
    final h = await _start(tester);
    await getIt<SettingsRepository>().setSyncSpace(_ada);
    _file.readFailure = const AuthFailure();
    final eve = FakeSettingsBackend();
    getIt.registerSingleton<SettingsBackend>(eve, instanceName: 'drive:eve@gmail.com');
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pumpAndSettle();
    await _tap(tester, _active);
    h.consent.address = 'eve@gmail.com';
    await _tap(tester, find.text('Ricollega'));
    expect(find.textContaining('Hai scelto un altro account'), findsOneWidget);
    expect(await getIt<SettingsRepository>().syncSpace(), _ada);
    expect((eve.reads, eve.writeAttempts), (0, 0));
    expect(h.keychain.values, isEmpty);
  });

  testWidgets('the active space with a token refused: «Ricollega» asks Google again', (tester) async {
    final h = await _start(tester);
    await getIt<SettingsRepository>().setSyncSpace(_ada);
    _file.readFailure = const AuthFailure();
    await tester.pumpAndSettle();
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pumpAndSettle();
    await _tap(tester, _active);
    expect(find.text('Spazio di sincronizzazione da ricollegare'), findsOneWidget);
    _file
      ..readFailure = null
      ..file = _sealed(account: false);
    await _tap(tester, find.text('Ricollega'));
    expect(h.consent.drives, 1);
    // The new token reads the file: now it asks for the key.
    expect(find.text('Questo dispositivo non è abbinato'), findsOneWidget);
  });

  testWidgets('Esc and the system\'s Indietro go to the step before; the focus starts on the main action', (
    tester,
  ) async {
    await _start(tester);
    expect(_focused(find.widgetWithText(PostinoButton, 'Collega Gmail')), isTrue);
    await _connect(tester);
    expect(find.text("Qui non c'è nulla"), findsOneWidget);
    expect(_focused(_another), isTrue);
    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await tester.pumpAndSettle();
    expect(find.text('Riprendi da un altro dispositivo'), findsOneWidget);
    expect(_focused(_drive), isTrue);
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(_resume, findsOneWidget);
    expect(_focused(find.widgetWithText(PostinoButton, 'Collega Gmail')), isTrue);
  });

  testWidgets('the welcome does not take the focus from a dialog opened before it', (tester) async {
    final h = await _start(tester);
    h.providerFor(_bob.id);
    await getIt<MailStore>().addAccount(_bob);
    await tester.pumpAndSettle();
    unawaited(
      showPostinoDialog<void>(
        tester.element(find.text('Posta unificata').first),
        title: 'Sopra',
        child: PostinoButton(label: 'Chiudi', autofocus: true, onPressed: () {}),
      ),
    );
    await tester.pumpAndSettle();
    await _remove(tester);
    await tester.pumpAndSettle();
    expect(_focused(find.widgetWithText(PostinoButton, 'Chiudi')), isTrue);
  });

  testWidgets('Dropbox: no file there, another account, then another space', (tester) async {
    final h = await _start(tester);
    await _tap(tester, _resume);
    await _tap(tester, _dropbox);
    expect(find.textContaining("Su Dropbox, con l'account ada@dropbox.example"), findsOneWidget);
    await _tap(tester, _another);
    expect(h.dropbox.runs, [false, true], reason: 'the second time the user must be able to pick');
    await _tap(tester, find.text('Scegli un altro spazio'));
    expect(_focused(_dropbox), isTrue, reason: 'on the service just tried');
    _file.file = _sealed();
    await _tap(tester, _drive);
    expect(_entry, findsOneWidget);
    expect(h.consent.drives, 1);
  });

  testWidgets('while the browser is open the row says so, the others are off, «Indietro» works', (tester) async {
    final handle = tester.ensureSemantics();
    final h = await _start(tester);
    final page = Completer<void>();
    h.dropbox.gate = page.future;
    await _tap(tester, _resume);
    await tester.tap(_dropbox);
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.descendant(of: _dropbox, matching: find.text('Continua nel browser…')), findsOneWidget);
    expect(tester.getSemantics(_dropbox), isSemantics(isLiveRegion: true));
    expect(tester.getSemantics(_drive), isSemantics(hasEnabledState: true, isEnabled: false));
    await tester.tap(_drive);
    await tester.tap(_dropbox);
    await tester.pump(const Duration(milliseconds: 500));
    expect((h.consent.drives, h.dropbox.runs.length), (0, 1));
    await tester.tap(_back);
    page.complete();
    await tester.pumpAndSettle();
    expect(_resume, findsOneWidget);
    await _nothingSaved(h);
    handle.dispose();
  });

  testWidgets('without a Dropbox App key there is still another space to choose', (tester) async {
    final h = await _start(tester);
    h.dropbox.available = false;
    await _connect(tester);
    await _tap(tester, find.text('Scegli un altro spazio'));
    expect(_dropbox, findsNothing);
    expect(_drive, findsOneWidget);
    expect(_s3Row, findsOneWidget);
  });

  group('a bucket (#463)', () {
    final connect = find.byKey(const ValueKey('bucket-connect'));
    final space = s3Access.bucket.space;
    Finder field(String name) =>
        find.descendant(of: find.byKey(ValueKey('bucket-$name')), matching: find.byType(EditableText));

    late FakeS3 s3;
    Future<Harness> start(WidgetTester tester) async {
      final h = await _start(tester, size: const Size(1200, 1400));
      s3 = FakeS3();
      h.answer = s3.handle;
      return h;
    }

    Future<void> submit(WidgetTester tester, {bool address = true}) async {
      if (address) {
        await tester.enterText(field('endpoint'), '${s3Access.bucket.endpoint}');
        await tester.enterText(field('name'), s3Access.bucket.name);
      }
      await tester.enterText(field('id'), s3Access.accessKeyId);
      await tester.enterText(field('secret'), s3Access.secretAccessKey);
      await _tap(tester, connect);
    }

    testWidgets('tried, paired: the Accounts arrive, and only then the keys are saved', (tester) async {
      final h = await start(tester);
      _file.file = _sealed();
      getIt.registerSingleton<SettingsBackend>(_file, instanceName: space.id);
      await _tap(tester, _resume);
      await _tap(tester, _s3Row);
      await submit(tester);
      expect(_entry, findsOneWidget);
      await _nothingSaved(h);
      await _type(tester, testSyncKey.code);
      expect(find.text('Posta unificata'), findsOneWidget);
      expect(await getIt<SettingsRepository>().syncSpace(), space);
      expect(h.keychain.values.keys, contains('bucket:${space.id}'));
    });

    testWidgets('a file that is damaged, or a bucket refused, is said in the form', (tester) async {
      final h = await start(tester);
      _file.file = 'x';
      await _tap(tester, _resume);
      await _tap(tester, _s3Row);
      await submit(tester);
      expect(find.textContaining('il file è danneggiato'), findsOneWidget);
      s3.conditional = false;
      await submit(tester);
      expect(find.textContaining('sovrascriversi a vicenda'), findsOneWidget);
      await _tap(tester, find.text('Annulla'));
      expect(_s3Row, findsOneWidget);
      await _nothingSaved(h);
    });

    testWidgets('no file there: another bucket, or another space', (tester) async {
      final h = await start(tester);
      await _tap(tester, _resume);
      await _tap(tester, _s3Row);
      await submit(tester);
      expect(find.textContaining('In ${space.address} non ci sono Impostazioni'), findsOneWidget);
      await _nothingSaved(h);
      await _tap(tester, find.text('Usa un altro bucket'));
      expect(connect, findsOneWidget);
      await _tap(tester, find.text('Annulla'));
      expect(find.text("Qui non c'è nulla"), findsOneWidget);
      await _tap(tester, find.text('Scegli un altro spazio'));
      expect(_focused(_s3Row), isTrue);
    });

    testWidgets('«Ricollega» in the welcome takes other keys for the same bucket only', (tester) async {
      await start(tester);
      final file = FakeSettingsBackend()..readFailure = const AuthFailure();
      getIt.registerSingleton<SettingsBackend>(file, instanceName: space.id);
      await getIt<SettingsRepository>().setSyncSpace(space);
      await tester.pumpAndSettle();
      await _tap(tester, find.textContaining('Sincronizzazione: Object storage S3'));
      await _tap(tester, find.text('Ricollega'));
      for (final name in ['endpoint', 'name']) {
        expect(tester.widget<EditableText>(field(name)).readOnly, isTrue);
      }
      expect(tester.widget<EditableText>(field('id')).focusNode.hasFocus, isTrue);
      file.readFailure = null;
      await submit(tester, address: false);
      expect(connect, findsNothing);
      expect(find.text('Ricollega'), findsNothing);
    });
  });

  testWidgets('by keyboard alone: Tab to «Uso già Postino», Enter, Enter', (tester) async {
    final h = await _start(tester);
    for (var i = 0; i < 4; i++) {
      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
    }
    await tester.pump();
    expect(_focused(find.byKey(const ValueKey('onboarding-space'))), isTrue);
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await tester.pumpAndSettle();
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await tester.pumpAndSettle();
    expect(h.consent.drives, 1);
  });

  testWidgets('the screen reader hears the title of each step, as a heading', (tester) async {
    final handle = tester.ensureSemantics();
    await _start(tester);
    for (final (title, next) in [
      ('Postino', _resume),
      ('Riprendi da un altro dispositivo', _drive),
      ("Qui non c'è nulla", null),
    ]) {
      expect(tester.getSemantics(find.text(title)), isSemantics(label: title, isHeader: true, namesRoute: true));
      if (next != null) await _tap(tester, next);
    }
    handle.dispose();
  });

  for (final (name, size) in [
    ('phone', const Size(360, 640)),
    ('tablet', const Size(820, 1180)),
    ('desktop', const Size(1440, 900)),
  ]) {
    for (final (locale, brightness) in [(AppLocale.it, Brightness.light), (AppLocale.en, Brightness.dark)]) {
      testWidgets('text at 200% on a $name (${locale.name}, ${brightness.name}): every step scrolls to its actions', (
        tester,
      ) async {
        tester.platformDispatcher.platformBrightnessTestValue = brightness;
        addTearDown(tester.platformDispatcher.clearPlatformBrightnessTestValue);
        tester.platformDispatcher.textScaleFactorTestValue = 2;
        addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
        await _start(tester, size: size, locale: locale);
        await _tap(tester, find.byKey(const ValueKey('onboarding-space')));
        expect(
          tester.element(_drive).pc.surface,
          (brightness == Brightness.dark ? PostinoColors.dark : PostinoColors.light).surface,
        );
        await _tap(tester, _drive);
        await _tap(tester, _back);
        await _tap(tester, _back);
        await getIt<SettingsRepository>().setSyncSpace(_ada);
        await tester.pumpAndSettle();
        await _tap(tester, find.byKey(const ValueKey('onboarding-space')));
        await _tap(tester, find.byKey(const ValueKey('onboarding-disconnect')));
        expect(find.byKey(const ValueKey('onboarding-space')), findsOneWidget);
      });
    }
  }
}
