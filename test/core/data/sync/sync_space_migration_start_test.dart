// The start of the app moves the older sync to its space before anything applies the Impostazioni (#459, ADR 0026).
// Its own file, so routefly's statics are fresh as in a real launch.
import 'package:flutter_test/flutter_test.dart';
import 'package:postino/core/data/device_settings_store.dart';
import 'package:postino/core/data/mail_store.dart';
import 'package:postino/core/data/postino_database.dart';
import 'package:postino/core/domain/account.dart';
import 'package:postino/core/domain/settings_repository.dart';
import 'package:postino/core/domain/sync_space.dart';
import 'package:postino/i18n/strings.g.dart';
import 'package:postino/main.dart';

import '../../../support/harness.dart';

const _account = 'gmail:ada@gmail.com';
const _space = SyncSpace(SyncService.drive, 'ada@gmail.com');

void main() {
  testWidgets('the removal of the Account already arrived takes its token, not the copy of the space', (tester) async {
    final h = await Harness.create();
    await h.addAccount('b');
    final db = getIt<PostinoDatabase>();
    h.providerFor(_account);
    await db.accountsDao.upsert(
      const Account(id: _account, address: 'ada@gmail.com', provider: ProviderKind.gmail, color: 0, position: 1),
    );
    h.keychain.values['oauth:$_account'] =
        '{"access":"a","refresh":"r","expiresAt":"2030-01-01T00:00:00Z",'
        '"scopes":["https://www.googleapis.com/auth/drive.appdata"]}';
    await db.deviceSettingsDao.write(legacySyncAccountKey, _account);
    await db.postinoSettingsDao.tombstoneAccount(_account, at: h.clock.now());

    LocaleSettings.setLocaleSync(AppLocale.it);
    await tester.pumpWidget(TranslationProvider(child: const PostinoApp()));
    await tester.pumpAndSettle();

    expect([for (final a in await getIt<MailStore>().accounts()) a.id], ['b']);
    expect(h.keychain.values, isNot(contains('oauth:$_account')));
    expect(await getIt<SettingsRepository>().syncSpace(), _space);
    expect(h.keychain.values['oauth:${_space.id}'], contains('"refresh":"r"'));
  });
}
