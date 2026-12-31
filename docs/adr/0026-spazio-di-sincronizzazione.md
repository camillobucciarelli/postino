---
status: Accettato
date: 2026-12-25
---

# Spazio di sincronizzazione separato dagli Account di posta

Il file delle Impostazioni di Postino sta oggi nel Drive di un Account Gmail collegato: chi usa solo iCloud, IMAP o Microsoft non può sincronizzare. Decisione del proprietario: il file sta in uno **Spazio di sincronizzazione**, uno spazio cloud che l'utente collega in «Sincronizza su…» e che non è un Account. Il primo è Google Drive, utilizzabile da tutti; il secondo è Dropbox; il terzo, per utenti esperti, è un object storage compatibile S3. Spec: #457.

Questa ADR sostituisce l'«Account di sincronizzazione» delle ADR [0016](0016-sincronizzazione-impostazioni.md) e [0019](0019-impostazioni-cifrate-e-credenziali-sincronizzate.md). Non cambiano il documento, l'unione, i tombstone, la cifratura, la Chiave di sincronizzazione e l'Abbinamento.

```
Account di posta (qualsiasi) ──► solo posta
«Sincronizza su…» ──► Spazio di sincronizzazione (al massimo uno)
                       ├─ Google Drive   (#459)
                       ├─ Dropbox        (#461)
                       └─ Object storage S3 (#463)
```

## Decisione

**Lo spazio.** È la coppia servizio e account cloud, per esempio Google Drive con un certo account Google. È un'Impostazione del dispositivo e ce n'è al massimo uno attivo. Senza uno spazio le Impostazioni restano locali e si possono esportare in un file (#143). Non ha posta e non compare tra gli Account, nemmeno se usa lo stesso account Google di un Account Gmail.

**Accesso.** Ogni spazio ha un consenso e un token propri (per S3 una coppia di chiavi, che segue le stesse regole del token), con i soli permessi che servono al file.

- **Google Drive:** `drive.appdata`, più `openid email` per mostrare l'indirizzo. Mai lo scope Gmail, e senza `include_granted_scopes`, che riporterebbe nel token i permessi della posta.
- **Dropbox:** accesso alla sola cartella dell'app, con OAuth e PKCE, senza App secret.
- **Object storage S3:** chiavi create dall'utente e limitate a un solo bucket (sotto).

**Token dello spazio.** Sta solo nel Portachiavi del dispositivo. Non entra mai nel file sincronizzato, perché serve per leggerlo, né nel database, nei log o nelle Segnalazioni di un problema. Fa eccezione il token copiato dalla migrazione (sotto), che è anche la credenziale di un Account. Se il servizio lo rifiuta, o se gli manca il permesso sul file, si chiede di ricollegare lo spazio: nessun Account diventa «da ricollegare».

**Dispositivo nuovo.** L'utente collega lo spazio e poi fa l'Abbinamento. Gli Account e le loro credenziali arrivano dal file, con le eccezioni dell'ADR 0019. I due dispositivi devono usare lo stesso spazio: stesso servizio e stesso account cloud.

- Collegare, abbinare e scollegare lo spazio è possibile anche senza Account, dall'onboarding. Senza Account le Impostazioni non si raggiungono (`OnboardingGate`). Serve anche dopo aver rimosso l'ultimo Account, perché la sincronizzazione resta accesa.
- Dall'onboarding il file si legge soltanto: se manca, di solito l'account Google è sbagliato, quindi non si crea. Token, chiave e spazio si salvano in quest'ordine, solo quando la chiave ha aperto il file: fino ad allora il token resta in memoria. Un errore riporta tutto com'era; un'app chiusa di forza tra una scrittura e l'altra può lasciare nel Portachiavi un token senza spazio, che nessuno usa.
- Chi riprende vuole gli Account del file: le rimozioni fatte prima su quel dispositivo cedono a qualunque copia nel file e non si caricano. Altrimenti il primo ciclo toglierebbe quegli Account da tutti i dispositivi.
- Se la chiave rimasta sul dispositivo apre già il file (spazio scollegato e poi ripreso), il codice non si chiede: chi non ha un altro dispositivo non potrebbe averlo.
- Finché il primo ciclo con lo spazio non riesce, un Account nuovo scrive la sua voce come a sincronizzazione spenta (`updatedAt` 0, ADR 0016). Altrimenti chi collega lo spazio, poi un Account e solo dopo si abbina imporrebbe a tutti i dispositivi colore e posizione predefiniti.

**Rimuovere un Account.** Non spegne la sincronizzazione e non tocca lo spazio, nemmeno con lo stesso account Google. I tombstone si caricano come ogni altra voce, quindi le attese e i casi speciali per l'Account di sincronizzazione (ADR 0016, «Account collegati») non servono più.

**Scollegare lo spazio.** Spegne la sincronizzazione solo su quel dispositivo e ne cancella il token.

- Il file resta nello spazio, cifrato, per gli altri dispositivi.
- Postino non revoca il grant: quello di Google vale per tutti i dispositivi e anche per la posta dello stesso account (ADR 0019, «Rimozione e revoca»).
- La Chiave di sincronizzazione resta sul dispositivo. Le voci non ancora caricate restano da caricare.

**Ricollegare lo spazio.** Se l'utente sceglie un account cloud diverso da quello di prima non è un ricollegamento ma un cambio di spazio, e si chiede conferma: altrimenti il dispositivo passerebbe in silenzio a un altro file. Backend e token si identificano con servizio e account, mai con il solo servizio.

**Cambiare spazio.** Lo spazio vecchio resta attivo finché il token del nuovo non è salvato. Le voci locali si uniscono con il file del nuovo spazio, se c'è. Se quel file è cifrato con un'altra chiave si chiede l'Abbinamento e non si sovrascrive nulla (ADR 0019, «Custodia»). Il file nello spazio vecchio resta lì, cifrato, e non si aggiorna più da quel dispositivo: ogni dispositivo va spostato a mano.

**Migrazione.** Chi sincronizza già non deve accedere di nuovo: lo spazio nasce dall'Account di sincronizzazione, con una copia del suo token e con lo stesso file.

- Il token si copia solo se ha `drive.appdata`. Può non averlo: un Account ricollegato con «Accedi» riceve un consenso senza Drive. Se gli scope salvati mancano (token precedenti a #321) si imparano con un rinnovo. Senza il permesso, senza token o con l'Account «da ricollegare» si chiede di collegare lo spazio.
- Avviene prima che partano `SettingsSync` e `AccountsSettingsMirror`, perché un tombstone già arrivato cancellerebbe il token da copiare. Scrive prima il token e poi il riferimento allo spazio, e si può ripetere dopo un'interruzione. Un Portachiavi bloccato si ritenta: non vale come token mancante.
- Il token copiato ha anche lo scope Gmail finché l'utente non ricollega lo spazio, ed è lo stesso che viaggia cifrato nel file come credenziale dell'Account. Rimuovere quell'Account non lo cancella, perché fermerebbe la sincronizzazione: la conferma di «Rimuovi» lo dice e propone di ricollegare lo spazio con il solo permesso di Drive.

## Modello di minaccia

Vale quello dell'ADR 0019, con «chi controlla Drive» che diventa «chi controlla lo spazio»: vede solo testo cifrato, e può cancellare il file o rimetterne una copia vecchia. Con Dropbox cambiano tre cose.

- **Il file è visibile.** Sta in una cartella dell'utente, che può spostarlo o cancellarlo per errore. Un dispositivo abbinato lo ricrea con le proprie voci e la stessa chiave. Un dispositivo senza chiave che arriva per primo trova il file assente, ne genera una sua, e gli altri devono abbinarsi di nuovo.
- **Le versioni precedenti restano.** Dropbox conserva per un periodo le versioni sostituite, cifrate con la chiave di allora. Con una chiave rubata, «Rigenera la chiave» protegge le scritture nuove ma non quelle versioni. Il rimedio è quello dell'ADR 0019: revocare le credenziali presso i Provider.
- **Un file in chiaro si rifiuta sempre.** L'ADR 0019 lo accetta da un dispositivo senza chiave, solo per la migrazione delle versioni vecchie. Su Dropbox quelle versioni non sono mai esistite: un file in chiaro non è di Postino. Un dispositivo senza chiave si ferma con un errore e non scrive nulla; uno con la chiave lo ignora e lo sostituisce con il proprio, cifrato. Senza chiave lo sostituisce solo l'utente, senza leggerlo, con «Rigenera la chiave» e la sua conferma: altrimenti dovrebbe cancellarlo a mano. Decisione del proprietario (2026-12-31).

## Scritture su Dropbox

Drive accetta copie doppie e le unisce; Dropbox ha un solo file, `/postino-settings.json`, e ogni scrittura nomina la revisione letta (`mode: update`, oppure `add` se il file non c'era, con `strict_conflict`).

- Se un altro dispositivo ha scritto, creato o cancellato il file nel frattempo, Dropbox rifiuta. Postino rilegge, unisce e riprova fino a quattro volte nello stesso ciclo; poi le voci aspettano il ciclo successivo.
- Due dispositivi senza chiave che creano il file insieme: vince il primo. L'altro butta la chiave appena creata e chiede l'Abbinamento.
- Lo spazio si identifica con l'indirizzo dell'account, come per Google: chi cambia l'indirizzo in Dropbox deve ricollegare lo spazio.

## Object storage S3

Terza fase, dopo Dropbox, per decisione del proprietario (#463): un bucket di object storage come Cloudflare R2, per utenti esperti. Cambiano solo il backend e il modo di collegarlo. Qui lo spazio è la coppia endpoint e bucket.

- **Generico, non solo R2.** R2 parla l'API S3: un solo backend, con endpoint, regione, bucket e chiavi scelti dall'utente, può servire anche altri servizi compatibili. Il supporto alle scritture condizionali va però verificato per ciascuno.
- **A favore.** Nessuna app da registrare né approvare, nessun limite di utenti, nessun browser. R2 accetta `If-Match` e `If-None-Match` in scrittura, quindi due dispositivi non si sovrascrivono. Con una lettura ogni 60 s un dispositivo sempre acceso fa circa 43 000 letture al mese, contro i 10 milioni gratuiti di R2.
- **Contro.** L'utente crea bucket e chiavi a mano e le inserisce su ogni dispositivo. Le chiavi non scadono da sole e, se create male, aprono tutti i bucket: la guida deve chiedere un token «Object Read & Write» limitato a un solo bucket.
- **Vincoli.** Solo HTTPS. Una prova di lettura e scrittura prima di salvare. Le chiavi seguono le regole del token dello spazio: solo nel Portachiavi, mai nel file. Se il servizio non supporta le scritture condizionali, il collegamento si rifiuta.

Decisioni del proprietario (2026-12-31):

- **Solo R2 è dichiarato compatibile** nei testi. Un altro servizio si collega se supera la prova, senza promesse.
- **Le chiavi si scrivono a mano su ogni dispositivo.** Il QR dell'Abbinamento non le contiene.
- **Un file in chiaro si rifiuta sempre**, come su Dropbox.

**La prova.** Il modulo prova il bucket prima di salvare qualsiasi cosa. Usa un oggetto con un nome a caso e non tocca mai `postino-settings.json`.

```
oggetto postino-prova-<caso>
GET                          ──► deve mancare (404)
PUT  If-None-Match: *        ──► deve riuscire
PUT  If-None-Match: *        ──► deve fallire (412): l'oggetto ora c'è
PUT  If-Match: "<sbagliato>" ──► deve fallire (412)
GET                          ──► deve dare il primo testo e il suo ETag
PUT  If-Match: "<letto>"     ──► deve riuscire
DELETE                       ──► se fallisce, il collegamento vale lo stesso
```

- R2 accetta una scrittura al secondo sullo stesso oggetto e rifiuta le altre con 429. Ogni scrittura, anche quella dei cicli, aspetta e riprova poche volte: solo così due dispositivi che creano il file insieme ricevono il 412 e chiedono l'Abbinamento.
- Un servizio che ignora le condizioni si rifiuta: perderebbe le voci di un dispositivo senza dirlo.
- Chiudere il modulo durante la prova non salva nulla.

**Le richieste.** Firma AWS Signature V4, scritta nel progetto con `crypto` e controllata con gli esempi ufficiali di AWS: nessuna dipendenza nuova. Il bucket sta nel percorso, non nel nome dell'host. Un redirect non si segue, perché porterebbe la firma a un altro host. Una firma vale solo se l'ora del dispositivo è giusta entro 15 minuti: quando il rifiuto dipende dall'ora, Postino lo dice invece di accusare le chiavi.

**Lo spazio e le chiavi.** Lo spazio si identifica con host e bucket, senza la regione. Nel database sta solo quel nome; regione e chiavi stanno nel Portachiavi. Chiavi rifiutate, bucket mancante e permesso negato chiedono di ricollegare lo spazio.

## Alternative considerate

- **Inviarsi un'email con il file allegato.** Funziona con ogni Provider, ma passa da SMTP e antispam, genera notifiche e copie in Inviati, e nella posta in arrivo chiunque può far arrivare un file falso. Scartata.
- **Un messaggio in una cartella dedicata**, scritto con APPEND, Graph o `messages.insert`. Evita l'invio, ma su IMAP la cartella è visibile e cancellabile da ogni altro client. L'[ADR 0004](0004-impostazioni-su-drive.md) aveva già scartato la bozza nascosta perché «dipende dal Provider e inquina la casella». Scartata.
- **Lasciare lo spazio dentro un Account Gmail e aggiungere Dropbox a parte.** Due modelli per la stessa scelta, e chi non usa Gmail resterebbe senza Drive. Scartata.
- **Chiedere un Account Gmail completo a chi vuole solo Drive.** Darebbe accesso alla posta senza motivo. Scartata.
- **Più spazi attivi insieme.** Due copie da tenere d'accordo, senza un vantaggio chiaro. Scartata.
- **Token dello spazio nel file sincronizzato.** Serve per leggere il file che lo conterrebbe. Scartata.
- **Cancellare il file quando si scollega o si cambia spazio.** Fermerebbe gli altri dispositivi che lo usano ancora. Scartata.

## Conseguenze

- La sincronizzazione funziona con qualsiasi indirizzo di posta, ma richiede un account Google o Dropbox, oppure un bucket S3. L'export e l'import restano per chi non ne ha.
- Togliere Postino dalle app autorizzate dell'account Google ferma sia lo spazio sia la posta di quell'account.
- Un dispositivo con una versione precedente dell'app continua a usare lo stesso file su Drive. Se riceve il tombstone del suo Account di sincronizzazione, lì la sincronizzazione si spegne, come oggi.
- Dropbox limita le app non approvate: da 50 utenti collegati ci sono due settimane per ottenere l'approvazione, poi i nuovi collegamenti si bloccano.
- Informativa, sito e testi degli store cambiano nella stessa PR che cambia il comportamento.

## Da verificare

Prima dell'implementazione, sulla documentazione ufficiale e con una prova reale.

1. **Drive (#459).** Il file nella `appDataFolder` è lo stesso dal client Google «App desktop» e da quello mobile con il solo consenso Drive. Il consenso solo Drive mostra o no l'avviso di app non verificata (#42), e conta o no nel tetto di 100 utenti dell'ADR 0001.
2. **Dropbox (#461).** Verificato il 2026-12-31:
   - il rinnovo con il solo `client_id` è accettato: con un token finto Dropbox risponde `invalid_grant` e non chiede il segreto;
   - la documentazione ufficiale descrive il rifiuto (`conflict`) di una scrittura con `rev` superata;
   - la pagina di consenso accetta `db-<app key>://2/token` e `http://localhost:53682`, e rifiuta `127.0.0.1`.

   Resta da provare con un account vero, su ogni piattaforma: l'accesso, il rinnovo dopo quattro ore, due dispositivi che scrivono insieme. Non è verificata la durata delle versioni precedenti.
3. **Object storage S3 (#463).** Verificato il 2026-12-31 sulla documentazione di Cloudflare: scritture condizionali, codici d'errore, limite di una scrittura al secondo per oggetto, lettura coerente dopo la scrittura. Resta da provare con un bucket R2 vero, prima della release: il collegamento, due dispositivi che scrivono insieme, un token di sola lettura.

## Fonti

Consultate il 2026-12-25, tramite ricerca web: estratti delle pagine, non le pagine intere.

- Google, scope di Drive (`drive.appdata` non è sensibile): https://developers.google.com/workspace/drive/api/guides/api-specific-auth
- Google, cartella dei dati dell'app: https://developers.google.com/workspace/drive/api/guides/appdata
- Dropbox, guida per gli sviluppatori (cartella dell'app, limiti di utenti): https://www.dropbox.com/developers/reference/developer-guide
- Dropbox, accesso offline: https://dropbox.tech/developers/using-oauth-2-0-with-offline-access
- Dropbox, riferimento dell'API HTTP (consenso, `upload`, errori), consultato il 2026-12-31 tramite Context7: https://www.dropbox.com/developers/documentation/http/documentation
- Forum Dropbox, rinnovo senza segreto: https://dropboxforum.com/discussions/101000014/using-refresh-token-without-client-secret/584036
- Forum Dropbox, scrittura con `rev`: https://community.dropbox.com/en/discussion/comment/397796
- Cloudflare R2, operazioni condizionali: https://developers.cloudflare.com/r2/api/s3/conditional-operations/
- Cloudflare R2, token e permessi: https://developers.cloudflare.com/r2/api/tokens/
- Cloudflare R2, prezzi e soglie gratuite: https://developers.cloudflare.com/r2/pricing/
- Cloudflare R2, codici d'errore, coerenza e giurisdizioni, consultati il 2026-12-31 tramite Context7: https://developers.cloudflare.com/r2/api/error-codes/, https://developers.cloudflare.com/r2/reference/consistency/, https://developers.cloudflare.com/r2/reference/data-location/
- AWS, firma Signature V4 ed esempi: https://docs.aws.amazon.com/AmazonS3/latest/API/sig-v4-header-based-auth.html
