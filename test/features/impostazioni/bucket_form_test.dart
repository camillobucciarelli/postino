// «Object storage S3» in «Sincronizza su…» (#463, ADR 0026): the form, its errors, what it saves, keyboard and screen
// reader. The storage is a fake that checks the signatures and the conditions.
import 'dart:async';

// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:postino/core/domain/account.dart';
import 'package:postino/core/domain/settings_repository.dart';
import 'package:postino/core/domain/sync_space.dart';
import 'package:postino/design_system/design_system.dart';
import 'package:postino/i18n/strings.g.dart';
import 'package:postino/main.dart';
import 'package:routefly/routefly.dart';

import '../../support/fake_s3.dart';
import '../../support/harness.dart';

const _drive = SyncSpace(SyncService.drive, 'ada@gmail.com');
final _space = s3Access.bucket.space;
final _entry = find.byKey(const ValueKey('settings-sync-space'));
final _connect = find.byKey(const ValueKey('bucket-connect'));
final _error = find.byKey(const ValueKey('bucket-error'));

Finder _field(String name) =>
    find.descendant(of: find.byKey(ValueKey('bucket-$name')), matching: find.byType(EditableText));

late FakeS3 _s3;

Future<Harness> _start(WidgetTester tester, {Size size = const Size(1200, 1400), double scale = 1}) async {
  tester.view
    ..physicalSize = size
    ..devicePixelRatio = 1;
  tester.platformDispatcher.textScaleFactorTestValue = scale;
  addTearDown(tester.view.reset);
  addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
  final h = await Harness.create();
  _s3 = FakeS3();
  h.answer = _s3.handle;
  await h.addAccount('a1', provider: ProviderKind.icloud);
  LocaleSettings.setLocaleSync(AppLocale.it);
  await tester.pumpWidget(TranslationProvider(child: const PostinoApp()));
  unawaited(Routefly.navigate(routePaths.impostazioni.path));
  await tester.pumpAndSettle();
  return h;
}

Future<void> _tap(WidgetTester tester, Finder f) async {
  await tester.ensureVisible(f);
  await tester.pumpAndSettle();
  await tester.tap(f);
  await tester.pumpAndSettle();
}

Future<void> _open(WidgetTester tester) async {
  await _tap(tester, _entry);
  await _tap(tester, find.byKey(const ValueKey('sync-s3')));
}

Future<void> _fill(WidgetTester tester, {String? endpoint, String? name, String? id, String? secret}) async {
  await tester.enterText(_field('endpoint'), endpoint ?? '${s3Access.bucket.endpoint}');
  await tester.enterText(_field('name'), name ?? 'postino');
  await tester.enterText(_field('id'), id ?? s3Access.accessKeyId);
  await tester.enterText(_field('secret'), secret ?? s3Access.secretAccessKey);
}

String _text(WidgetTester tester, String name) => tester.widget<EditableText>(_field(name)).controller.text;

Future<SyncSpace?> _saved() => getIt<SettingsRepository>().syncSpace();

void main() {
  testWidgets('a good bucket becomes the space, and the first cycle reads the file there', (tester) async {
    final h = await _start(tester);
    await _open(tester);
    await _fill(tester);
    await _tap(tester, _connect);
    expect(_connect, findsNothing);
    expect(await _saved(), _space);
    expect(h.keychain.values.keys, ['bucket:${_space.id}']);
    expect(
      find.descendant(of: _entry, matching: find.text('Object storage S3 · acme.r2.cloudflarestorage.com/postino')),
      findsOneWidget,
    );
    expect(find.textContaining('sta nel tuo bucket'), findsOneWidget);
    expect(_s3.objects, isEmpty, reason: 'nothing to upload yet, and nothing left by the trial');
    expect(_s3.requests.last.url.path, '/postino/postino-settings.json');
  });

  testWidgets('the endpoint as Cloudflare shows it brings the bucket', (tester) async {
    await _start(tester);
    await _open(tester);
    await _fill(tester, endpoint: '${s3Access.bucket.endpoint}/postino', name: '');
    await _tap(tester, _connect);
    expect(await _saved(), _space);
  });

  testWidgets('what is missing or wrong is said at its field, and nothing is sent', (tester) async {
    await _start(tester);
    await _open(tester);
    await _tap(tester, _connect);
    expect(find.textContaining("Scrivi l'indirizzo del servizio"), findsOneWidget);
    expect(find.textContaining('Scrivi il nome del bucket'), findsOneWidget);
    expect(find.textContaining('Incolla la chiave per intero'), findsNWidgets(2));

    expect(tester.widget<EditableText>(_field('endpoint')).focusNode.hasFocus, isTrue);

    await _fill(tester, endpoint: 'http://acme.r2.cloudflarestorage.com');
    await _tap(tester, _connect);
    expect(tester.widget<EditableText>(_field('endpoint')).focusNode.hasFocus, isTrue, reason: 'from the last field');
    expect(find.textContaining('Postino non usa connessioni in chiaro'), findsOneWidget);

    await _fill(tester, endpoint: '${s3Access.bucket.endpoint}/other');
    await _tap(tester, _connect);
    expect(find.textContaining('un bucket diverso'), findsOneWidget);
    expect(_s3.requests, isEmpty);
    expect(await _saved(), isNull);
  });

  for (final (name, status, code, message) in [
    ('wrong keys', 401, 'Unauthorized', 'non accetta queste chiavi'),
    ('no bucket', 404, 'NoSuchBucket', 'Questo bucket non esiste'),
    ('no permission', 403, 'AccessDenied', '«Object Read & Write» che comprenda'),
    ('a wrong clock', 403, 'RequestTimeTooSkewed', "L'ora di questo dispositivo"),
    ('too many requests', 429, 'TooManyRequests', 'ha ricevuto troppe richieste. Riprova tra poco'),
    ('the service down', 503, 'ServiceUnavailable', "L'endpoint non risponde"),
    ('not an S3 API', 404, null, 'La prova del bucket non è riuscita'),
  ]) {
    testWidgets('$name: said in the form, which keeps what was typed and saves nothing', (tester) async {
      final h = await _start(tester);
      await _open(tester);
      await _fill(tester);
      _s3.answer = (_) => FakeS3.refusal(status, code);
      await _tap(tester, _connect);
      expect(find.descendant(of: _error, matching: find.textContaining(message)), findsOneWidget);
      expect(_text(tester, 'secret'), s3Access.secretAccessKey);
      expect(await _saved(), isNull);
      expect(h.keychain.values, isEmpty);

      _s3.answer = null;
      await _tap(tester, _connect);
      expect(await _saved(), _space);
    });
  }

  testWidgets('a service that ignores the conditions is refused', (tester) async {
    await _start(tester);
    _s3.conditional = false;
    await _open(tester);
    await _fill(tester);
    await _tap(tester, _connect);
    expect(find.descendant(of: _error, matching: find.textContaining('sovrascriversi a vicenda')), findsOneWidget);
    expect(await _saved(), isNull);
  });

  testWidgets('another region: «Avanzate» opens on it, and signs with it', (tester) async {
    await _start(tester);
    await _open(tester);
    expect(_field('region'), findsNothing);
    await _fill(tester);
    _s3.answer = (_) => FakeS3.refusal(400, 'AuthorizationHeaderMalformed');
    await _tap(tester, _connect);
    expect(_text(tester, 'region'), 'auto');
    await tester.enterText(_field('region'), 'eu west');
    await _tap(tester, find.byKey(const ValueKey('bucket-advanced')));
    await _tap(tester, _connect);
    expect(find.textContaining('Scrivi la regione'), findsOneWidget);
    expect(tester.widget<EditableText>(_field('region')).focusNode.hasFocus, isTrue);
    await tester.enterText(_field('region'), 'eu-west-1');
    await _tap(tester, _connect);
    expect(_s3.requests.last.headers['authorization'], contains('/eu-west-1/s3/'));
  });

  testWidgets('left while the bucket is tried: nothing saved', (tester) async {
    final h = await _start(tester);
    await _open(tester);
    await _fill(tester);
    final gate = Completer<void>();
    _s3.gate = gate.future;
    await tester.tap(_connect);
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.byType(PostinoSpinner), findsWidgets);
    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    // The answer comes while the form is still closing.
    await tester.pump(const Duration(milliseconds: 20));
    gate.complete();
    await tester.pumpAndSettle();
    expect(_connect, findsNothing);
    expect(_entry, findsOneWidget, reason: 'the page under the form stays');
    expect(await _saved(), isNull);
    expect(h.keychain.values, isEmpty);
    expect(_s3.objects, isEmpty);
  });

  testWidgets('from Drive it asks first: Annulla goes back to the form as it was', (tester) async {
    final h = await _start(tester);
    await _tap(tester, _entry);
    await _tap(tester, find.byKey(const ValueKey('sync-drive')));
    await _open(tester);
    await _fill(tester);
    await _tap(tester, _connect);
    expect(find.text('Cambiare spazio di sincronizzazione?'), findsOneWidget);
    expect(find.byType(PostinoSpinner), findsNothing, reason: 'nothing goes on under a question');
    await _tap(tester, find.text('Annulla').last);
    expect(await _saved(), _drive);
    expect(_text(tester, 'name'), 'postino');
    expect(_error, findsNothing);
    await _tap(tester, _connect);
    await _tap(tester, find.text('Cambia spazio'));
    expect(await _saved(), _space);
    expect(h.keychain.values.keys, ['bucket:${_space.id}']);
  }, variant: const TargetPlatformVariant({TargetPlatform.android, TargetPlatform.macOS}));

  for (final (code, status, reason) in [
    ('Unauthorized', 401, 'non accetta queste chiavi'),
    ('AccessDenied', 403, 'non possono leggere e scrivere'),
    ('NoSuchBucket', 404, 'Questo bucket non esiste'),
  ]) {
    testWidgets('keys refused later ($code): «Ricollega» opens the form on the bucket, with no keys', (tester) async {
      await _start(tester);
      await _open(tester);
      await _fill(tester);
      await _tap(tester, _connect);
      _s3.answer = (_) => FakeS3.refusal(status, code);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await tester.pumpAndSettle();
      final banner = find.byKey(const ValueKey('settings-sync-reconnect'));
      expect(find.descendant(of: banner, matching: find.textContaining(reason)), findsOneWidget);
      await _tap(tester, find.text('Ricollega'));
      expect(_text(tester, 'endpoint'), '${s3Access.bucket.endpoint}');
      expect(_text(tester, 'name'), 'postino');
      expect((_text(tester, 'id'), _text(tester, 'secret')), ('', ''));
      _s3.answer = null;
      await _fill(tester);
      await _tap(tester, _connect);
      expect(find.text('Ricollega'), findsNothing);
      expect(find.byKey(const ValueKey('settings-sync-done')), findsOneWidget);
    });
  }

  testWidgets('a wrong clock in a cycle: its reason and «Riprova», not «Ricollega»', (tester) async {
    await _start(tester);
    await _open(tester);
    await _fill(tester);
    await _tap(tester, _connect);
    _s3.answer = (_) => FakeS3.refusal(403, 'RequestTimeTooSkewed');
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pumpAndSettle();
    final error = find.byKey(const ValueKey('settings-sync-error'));
    expect(find.descendant(of: error, matching: find.textContaining("L'ora di questo dispositivo")), findsOneWidget);
    expect(find.descendant(of: error, matching: find.text('Riprova')), findsOneWidget);
    expect(find.text('Ricollega'), findsNothing);
  });

  testWidgets('with a slow keychain one form opens, not two', (tester) async {
    final h = await _start(tester);
    await _open(tester);
    await _fill(tester);
    await _tap(tester, _connect);
    final gate = Completer<void>();
    h.keychain.readGate = gate.future;
    await _open(tester);
    await tester.tap(_entry);
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('sync-s3')), findsNothing);
    gate.complete();
    await tester.pumpAndSettle();
    expect(_connect, findsOneWidget);
    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await tester.pumpAndSettle();
    await _open(tester);
    expect(_connect, findsOneWidget, reason: 'closed, it opens again');
  });

  testWidgets('from the keyboard: the focus starts on the endpoint, Enter in a field connects', (tester) async {
    await _start(tester);
    await _open(tester);
    expect(tester.widget<EditableText>(_field('endpoint')).focusNode.hasFocus, isTrue);
    await _fill(tester);
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await tester.pumpAndSettle();
    expect(await _saved(), _space);
  });

  testWidgets('the row says it opens a form, and the fields their names', (tester) async {
    final handle = tester.ensureSemantics();
    await _start(tester);
    await _tap(tester, _entry);
    expect(
      tester.getSemantics(find.byKey(const ValueKey('sync-s3'))),
      isSemantics(
        label: 'Object storage S3\nPer esperti: un tuo bucket, per esempio su Cloudflare R2',
        hint: 'Apre un modulo',
      ),
    );
    await _tap(tester, find.byKey(const ValueKey('sync-s3')));
    for (final (name, label) in [('name', 'Bucket'), ('id', 'Access Key ID'), ('secret', 'Secret Access Key')]) {
      expect(tester.getSemantics(_field(name)), isSemantics(label: label, isTextField: true));
    }
    expect(
      tester.getSemantics(find.byKey(const ValueKey('bucket-advanced'))),
      isSemantics(label: 'Avanzate', isButton: true, hasExpandedState: true, isExpanded: false),
    );
    handle.dispose();
  });

  testWidgets('on a phone with the text at 200% everything can be reached', (tester) async {
    await _start(tester, size: const Size(360, 720), scale: 2);
    await _open(tester);
    await _tap(tester, find.byKey(const ValueKey('bucket-advanced')));
    await _tap(tester, _connect);
    expect(tester.takeException(), isNull);
    expect(find.textContaining('Scrivi il nome del bucket'), findsOneWidget);
    expect(_field('endpoint').hitTestable(), findsOneWidget, reason: 'the first error is in sight');
  });
}
