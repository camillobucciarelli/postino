# Postino

Postino è un client email multi-account scritto in Flutter.

## Codegen

```sh
tool/ci/codegen.sh
```

Lo script esegue in fila tre generatori e formatta il risultato: `routefly` rigenera le rotte da `lib/app` (tramite `tool/ci/routefly.dart`, che ne fissa l'ordine); `slang` rigenera le traduzioni (config in `slang.yaml`); `build_runner` rigenera la dependency injection (injectable). Il codice generato è committato.

## Android: flavor

Su Android ogni build nomina il flavor: `--flavor site` per l'APK del sito, `--flavor store` per Google Play (ADR 0023), ad esempio `flutter run --flavor site`.

## Client OAuth di Google

Il client ID non sta nel repository: si passa all'avvio, altrimenti l'onboarding mostra l'errore.

```sh
flutter run --dart-define=GOOGLE_CLIENT_ID=<id>.apps.googleusercontent.com
```

Su iOS, Android e macOS serve un client di tipo iOS (callback sullo schema `com.googleusercontent.apps.<id>`); su Windows e Linux un client "App desktop", passato con `--dart-define=GOOGLE_DESKTOP_CLIENT_ID=<id>` e `--dart-define=GOOGLE_DESKTOP_CLIENT_SECRET=<secret>` (callback su `http://localhost:53682`).

Tutte le chiavi stanno in `.env.dart.define.example.json`: copiato in `.env.dart.define.json` (ignorato da git) con i valori veri, basta `flutter run --dart-define-from-file=.env.dart.define.json`. L'app sceglie da sola il client della piattaforma.

## Client OAuth di Microsoft

Per gli account personali Outlook.com, Hotmail, Live e MSN e per quelli di lavoro o scuola Microsoft 365 (endpoint `common`). Anche questo client ID non sta nel repository:

```sh
flutter run --dart-define=MICROSOFT_CLIENT_ID=<application id>
```

L'app va registrata su Microsoft Entra ID come «Accounts in any organizational directory and personal Microsoft accounts» (`signInAudience: AzureADandPersonalMicrosoftAccount`, richiesto dall'endpoint `common`), client pubblico (nessun secret), con i redirect URI di «Mobile and desktop applications» `msal<application id>://auth` (iOS, Android e macOS) e `http://localhost` (Windows e Linux, loopback sulla porta `53682`), e i permessi delegati di Microsoft Graph `Mail.ReadWrite`, `Mail.Send`, `MailboxSettings.ReadWrite` (chiesto solo per le Regole), `User.Read`, `offline_access`, `openid` ed `email`. In CI i valori di `.env.dart.define.example.json` stanno tutti nel secret `ENV_DART_DEFINE`, un oggetto JSON con le stesse chiavi. Senza, «Collega Outlook» mostra l'errore.

## App Dropbox

Serve solo per lo Spazio di sincronizzazione su Dropbox (ADR 0026). L'App key non sta nel repository; senza, Postino propone solo Google Drive:

```sh
flutter run --dart-define=DROPBOX_APP_KEY=<app key>
```

L'app si crea nella [console di Dropbox](https://www.dropbox.com/developers/apps) così:

- **Accesso:** «Scoped access», tipo «App folder».
- **Permessi:** `account_info.read`, `files.content.read`, `files.content.write`.
- **Redirect URI:** `db-<app key>://2/token` (iOS, Android e macOS) e `http://localhost:53682` (Windows e Linux). `localhost` va aggiunto a mano: Dropbox accetta solo gli indirizzi in elenco.
- **App secret:** non serve e non va mai messo nell'app, perché al suo posto c'è PKCE.

## Verifica

```sh
flutter analyze && flutter test
```

## Documentazione

- Decisioni architetturali: [`docs/adr`](docs/adr)
- Linguaggio di dominio: [`GLOSSARY.md`](GLOSSARY.md)

## Licenza

Copyright (C) 2026 Camillo Bucciarelli

Questo programma è software libero: puoi ridistribuirlo e/o modificarlo secondo i termini della GNU Affero General Public License pubblicata dalla Free Software Foundation, nella versione 3 della licenza oppure (a tua scelta) in una versione successiva (`AGPL-3.0-or-later`). Vedi [LICENSE](LICENSE).

I permessi aggiuntivi previsti dalla sezione 7 della licenza, per la distribuzione sugli store, sono in [LICENSE-EXCEPTIONS.txt](LICENSE-EXCEPTIONS.txt).

## Sicurezza

Le vulnerabilità si segnalano in privato: vedi [SECURITY.md](SECURITY.md).
