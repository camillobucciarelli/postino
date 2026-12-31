# App Review notes (inglese)

Testo per il campo **App Review Information → Notes** di App Store Connect. Le credenziali dell'account demo **non stanno nel repo**: i segnaposto `<…>` li compila il titolare in App Store Connect (campi *Sign-in required* / *User name* / *Password* più il blocco delle note), vedi [checklist-titolare.md](checklist-titolare.md). Il testo sotto è in inglese perché lo legge il revisore Apple.

```
Postino is an email client. It has NO Postino account and NO sign-in of its own: the user connects the mailboxes they already have. There is no developer backend; the app talks directly to the user's mail providers.

HOW TO TRY THE APP (demo account)
1. On first launch, tap "Other IMAP" (or "Add Account" > "IMAP" in Settings).
2. Email address: <DEMO_EMAIL>
   Password: <DEMO_PASSWORD>
   The servers are found automatically. If not, tap "Set up the servers manually" and enter:
   IMAP: <IMAP_HOST>, port <IMAP_PORT>, SSL/TLS
   SMTP: <SMTP_HOST>, port <SMTP_PORT>, <SSL/TLS or STARTTLS>
3. Tap "Connect". Sample messages appear in the unified Inbox within a few seconds.
4. Things to try: open a message; swipe a row (Archive / Mark as read by default); tap the search icon and type a word, or "from:<sender>"; write a message and tap Send (a short Undo window follows); open Settings > Swipe actions.
The demo account is dedicated to this review and contains no personal data. Please do not remove it: "Remove Account" only deletes the local copy on the device.

GMAIL: "GOOGLE HASN'T VERIFIED THIS APP"
"Connect Gmail" uses Google OAuth. Our Google OAuth verification (restricted Gmail scope) is still in progress, so Google shows the "Google hasn't verified this app" warning on its own sign-in screen. It does not affect the other providers. For this reason the demo account is IMAP: you do not need a Gmail account to review the app.

ON-DEVICE AI (optional feature)
Postino can assign labels automatically ("Automatic labels"), for Gmail accounts only (IMAP and Outlook accounts use folders, so the feature does not apply to the demo account). The model runs entirely on the device: no message content is sent to any server and there is no cloud AI. The model is NOT bundled: it is downloaded once, the first time the user turns the feature on, from Hugging Face (huggingface.co, about 165 MB on iPhone and iPad; the file is checked against a fixed size and SHA-256). On Wi-Fi it starts right away; on cellular it asks for confirmation first. It cannot be tried with the IMAP demo account. The rest of the app works without the download.

SETTINGS SYNC IN THE USER'S OWN CLOUD SPACE (optional, off by default)
Settings > Sync to... lets the user keep Postino's settings (connected accounts' addresses and credentials, colors, swipe actions, automatic-label setup) in sync between their own devices. It stores one small file in the user's OWN cloud space, which they choose: the hidden app-data folder of Google Drive (drive.appdata scope), or Postino's own folder in Dropbox (an "App folder" app, with no access to other files), or, for expert users, a private S3-compatible bucket of their own (for example Cloudflare R2), whose address and access keys they type in; those keys stay in the device keychain. The whole file is encrypted with AES-256-GCM; the key is random, stays in the keychain of the user's devices and passes between them only by pairing (a QR scanned with the camera, or a typed code), never through the cloud space. Neither Google, Dropbox, the bucket's provider nor the developer can read the file. It never contains mail, and there is no Postino server involved. Any Google or Dropbox account works, even with the IMAP demo account alone; the consent asks only for that folder and the email address. The app works without it.

NO ACCOUNT, NO TRACKING, NO PURCHASES
- No Postino account and no sign-up. Google and Microsoft are only mail providers the user connects, not a way to log in to Postino.
- No ads, no analytics, no tracking, no automatic crash collection, no push-notification server. New-mail notifications are created on the device by checking the mailbox in the background.
- No in-app purchases or subscriptions.
- Mail and credentials stay on the device: the local database is encrypted (SQLCipher) and its key, and the account tokens/passwords, are in the system Keychain. Files attached to drafts are kept as encrypted copies in the app's folder while a draft needs them (copies made by version 1.7.0 or earlier stay unencrypted until deleted).
- "Report a problem" (Settings) only prepares an email draft with an error log that the user reads and decides whether to send.

PRIVACY POLICY
https://postino.camillobucciarelli.dev/en/privacy.html (also linked in the app's Settings).

CONTACT
camillo@bucciarelli.dev
```

## Note per il titolare (non incollare)

- Il passo 1 usa i testi inglesi dell'app («Other IMAP», «Add Account», «Set up the servers manually», «Connect», «Sync to…», «Automatic labels»): verificati in `lib/i18n/en.i18n.json`.
- L'account demo non è Gmail perché, finché #42 non si chiude, il revisore non potrebbe completare l'accesso senza l'avviso di Google.
- Il campo *Sign-in required* di App Store Connect va su **Sì** e porta le credenziali dell'account IMAP.
- Il testo sopra è quello incollato in App Store Connect il 16/11/2026: senza il blocco facoltativo sull'account Outlook, per stare nei 4000 caratteri. Le modifiche successive (i file allegati alle Bozze, #416, e qualche taglio) vanno incollate con il prossimo invio della versione che cifra quei file: fino alla 1.7.0 le copie sono in chiaro.
- Il link all'informativa nelle Impostazioni c'è (#323 è unita).

## Variante macOS (incollata nel record macOS)

Stesso testo, con «click» al posto di «tap» e senza i dettagli su iPhone. Il testo esatto incollato è in App Store Connect: qui non è riportato per intero.
