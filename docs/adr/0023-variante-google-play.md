---
status: Accettato
date: 2026-11-16
---

# Variante Google Play: i flavor Android `site` e `store`

Decisione del titolare del 16/11/2026 (#345): Postino esce anche su Google Play, accanto all'APK del sito (#121), che resta com'è. Su Play l'aggiornamento lo fa Play, e il dialogo di sistema a un tocco per l'esclusione dall'ottimizzazione batteria (Notifiche immediate, #214) non c'è: il suo permesso è materia di policy.

## Decisione

In `android/app/build.gradle.kts` c'è la dimensione `distribution` con due product flavor, **`site`** e **`store`**, entrambi con l'applicationId `com.cbucciarelli.postino`. È lo stesso meccanismo del Mac (ADR 0021): `--flavor store` imposta `appFlavor`.

- **Ogni build Android nomina il flavor.** Con dei product flavor `flutter build apk` senza `--flavor` non sa quale APK cercare, quindi l'APK del sito si costruisce con `--flavor site` e finisce in `build/app/outputs/flutter-apk/app-site-release.apk`. Lo fanno la release di officina e `tool/ci/build.sh` (job `gate / build (android)` di `ci.yml`). Il flavor `site` non ha sorgenti né manifest propri: è il build di prima con un altro nome.
- **Dart**: con il flavor `store` `appUpdaterFor` dà l'updater non supportato anche su Android, come sul Mac App Store: niente avviso di aggiornamento né link all'APK del sito. `ChannelImmediateNotifications.exemptionInSettings` è vero con `appFlavor == 'store'` e la riga «Notifiche immediate» delle Impostazioni del dispositivo cambia descrizione (`immediateNotificationsBodySettings`): Postino apre le impostazioni dell'ottimizzazione batteria, dove l'utente sceglie di non ottimizzarlo. Etichetta semantica (titolo e descrizione) e navigazione da tastiera (ADR 0014) restano quelle dell'interruttore, coperte da `test/features/impostazioni/immediate_notifications_test.dart` per entrambe le varianti.
- **Manifest**: `android/app/src/store/AndroidManifest.xml` toglie `REQUEST_IGNORE_BATTERY_OPTIMIZATIONS` dal manifest unito con `tools:node="remove"`. `tool/ci/battery_permission_check.sh` lo controlla su APK e AAB (`aapt2 dump permissions`): il job `gate / build (android)` di `ci.yml` costruisce entrambi i flavor come la release e verifica che il sito lo dichiari e lo store no.
- **Kotlin**: `BatteryExemption.request` apre il dialogo `ACTION_REQUEST_IGNORE_BATTERY_OPTIMIZATIONS` se l'app ha il permesso, altrimenti la schermata `ACTION_IGNORE_BATTERY_OPTIMIZATION_SETTINGS` (e, se il dispositivo non ce l'ha, la pagina di Postino nelle impostazioni). Il permesso è di livello normale, quindi è concesso esattamente quando il manifest unito lo dichiara: l'intent lo sceglie il manifest, cioè ciò che Play esamina. Il testo della riga lo sceglie Dart con `isStoreFlavor(appFlavor)` (`lib/core/data/store_flavor.dart`, lo stesso predicato dell'updater), perché serve in modo sincrono al build del widget; che flavor e manifest coincidano lo garantisce `battery_permission_check.sh` in CI.
- **Firma**: Gradle non conosce la chiave di upload e firma ogni release con le chiavi debug; la chiave di upload la mette officina in un job a parte, che non esegue codice dell'app e controlla il certificato prima di pubblicare.

## Pipeline verso Google Play (fetta 2)

La fa la release condivisa di [officina](https://github.com/camillobucciarelli/officina#android-androidyml) (`android.yml`), uguale per tutte le app: build dei due flavor, firma con la chiave di upload, verifica, APK su R2 e AAB su Play, sulla traccia e con lo stato di `GOOGLE_PLAY_TRACK` e `GOOGLE_PLAY_RELEASE_STATUS`. Il segreto `PLAY_SERVICE_ACCOUNT_JSON_BASE64` sta nell'environment `play-store`.

Fonti Google verificate il 16/11/2026: [Edits](https://developers.google.com/android-publisher/edits) («You can only use this API to make changes to an existing app (that has at least one APK uploaded)»: il primo AAB va caricato a mano dalla Console); [edits.bundles.upload](https://developers.google.com/android-publisher/api-ref/rest/v3/edits.bundles/upload) (il documento discovery dell'API dichiara `application/octet-stream` fino a 50 GB); [edits.tracks.update](https://developers.google.com/android-publisher/api-ref/rest/v3/edits.tracks/update) e [stati della release](https://developers.google.com/android-publisher/api-ref/rest/v3/edits.tracks) (`draft`: «The release's APKs are not being served to users»); [edits.commit](https://developers.google.com/android-publisher/api-ref/rest/v3/edits/commit); scope `https://www.googleapis.com/auth/androidpublisher`; [JWT del service account](https://developers.google.com/identity/protocols/oauth2/service-account). Il rifiuto delle release non `draft` per le app in bozza non è descritto in una pagina di Google: il messaggio d'errore dell'API è quello riportato da più integrazioni (Codemagic, FlutterFlow); per questo lo script ripiega su `draft` solo a fronte di quel messaggio.

## Firma: la stessa chiave dell'APK del sito

Decisione del titolare del 16/11/2026: su Play l'app è firmata con la **stessa chiave dell'APK del sito**, così la build di Play e quella del sito si aggiornano a vicenda. Alla creazione dell'app Google aveva generato una sua chiave di firma; la Play Console la sostituisce con «Change key → Export and upload a key from Java keystore», che vuole uno ZIP prodotto dallo strumento PEPK di Google.

- L'esportazione ha girato il 18/11/2026: il workflow una tantum `play-key-export.yml` e `play_key_export.sh`, che eseguivano PEPK sul keystore dei segreti, sono stati tolti con il passaggio alla release di officina. Stanno nella storia di git.

Conseguenze:

- La chiave privata dell'APK del sito viene **consegnata a Google**, cifrata con la chiave pubblica di Play: lo ZIP lo legge solo Google, e la chiave resta anche nei segreti GitHub.
- La chiave attuale resta anche **chiave di upload**: la pipeline firma l'AAB con lo stesso keystore. Google consiglia una chiave di upload separata, che si può registrare in seguito dalla Console; finché non c'è, la compromissione dei segreti compromette anche la chiave di firma di Play.
- APK del sito e build di Play hanno la stessa firma: un utente passa dall'una all'altra senza disinstallare.

## Verificato sulle fonti Google (16/11/2026)

- [Doze e App Standby, «Support for other use cases»](https://developer.android.com/training/monitoring-device-state/doze-standby#support_for_other_use_cases): la maggior parte delle app può usare l'intent `ACTION_IGNORE_BATTERY_OPTIMIZATION_SETTINGS`; solo quelle con un caso d'uso accettabile `ACTION_REQUEST_IGNORE_BATTERY_OPTIMIZATIONS`. La nota dice che le policy di Google Play vietano di chiedere l'esenzione diretta salvo che la funzione principale dell'app ne sia compromessa. Nella [tabella dei casi accettabili](https://developer.android.com/training/monitoring-device-state/doze-standby#exemption-cases) un'app di messaggistica che non può usare FCM per una dipendenza da un altro servizio è «Acceptable»: Postino potrebbe rientrarci, ma la decisione del titolare è non affidarsi alla revisione.
- [`Settings.ACTION_IGNORE_BATTERY_OPTIMIZATION_SETTINGS`](https://developer.android.com/reference/android/provider/Settings#ACTION_IGNORE_BATTERY_OPTIMIZATION_SETTINGS) (API 23): nessun input, nessun permesso richiesto. `ACTION_REQUEST_IGNORE_BATTERY_OPTIMIZATIONS` invece richiede il permesso `REQUEST_IGNORE_BATTERY_OPTIMIZATIONS` e il package nell'URI.
- [Device and Network Abuse](https://support.google.com/googleplay/android-developer/answer/9888379), la policy di Play: non nomina il permesso, ma vieta di aggirare la gestione dell'energia di sistema alle app non idonee all'allowlist.

## Alternative scartate

- **Un solo flavor `store`** lasciando l'APK del sito senza flavor: Gradle definisce allora solo varianti `store`, e il build senza `--flavor` non produce più `app-release.apk`.
- **Flavor definiti solo quando il task Gradle li nomina** (`gradle.startParameter.taskNames`), per lasciare invariati i comandi: un trucco che Android Studio e la sincronizzazione di Gradle non vedono.
- **`BuildConfig.FLAVOR` in Kotlin** per scegliere l'intent: il dialogo senza il permesso fallirebbe; il permesso dice già quale intent l'app può usare.
- **Chiedere al canale se c'è il permesso** per scegliere il testo: una chiamata asincrona in più a ogni build della riga, per un'informazione che il flavor dà già e che la CI tiene allineata al manifest.
- **`default-flavor` nel `pubspec.yaml`**: vale per tutte le piattaforme, e su macOS e iOS richiederebbe uno schema `site`.

## Conseguenze

- `flutter run` su Android vuole `--flavor site` (o `store`); macOS, iOS e gli altri desktop non cambiano.
- Il job `gate / build (android)` di `ci.yml` costruisce due varianti invece di una.
- Il build dell'AAB e l'upload su Play sono di officina (sezione «Pipeline verso Google Play»); scheda e dichiarazioni della Play Console la fetta 3.
- Su alcuni dispositivi la schermata di sistema mostra di default solo le app non ottimizzate: l'utente deve scegliere «Tutte le app» per trovare Postino. Il testo della riga non lo dice perché varia per produttore; si verifica con TalkBack sulla prima build della variante.
