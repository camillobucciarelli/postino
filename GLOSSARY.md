# Postino

Client di posta personale multi-account: riunisce in un unico posto le caselle email dell'utente e gli permette di smistare i messaggi in modo rapido e uniforme, a prescindere da dove sono ospitati.

## Language

### Caselle

**Account**:
Una casella di posta collegata dall'utente, identificata da un indirizzo email e dal suo Provider: lo stesso indirizzo con due Provider sono due Account. Ogni Account ha un proprio colore.
_Avoid_: Profilo, utente, casella

**Provider**:
Il servizio che ospita un Account (Gmail, Outlook, iCloud, IMAP generico).
_Avoid_: Servizio, server

**Da ricollegare**:
Lo stato di un Account il cui Provider non accetta più il suo accesso (password cambiata, accesso revocato). La sua posta resta leggibile, le azioni in attesa restano in sospeso e l'utente è invitato ad accedere di nuovo.
_Avoid_: Disconnesso, errore di login

**Conflitto**:
Un'Azione fatta offline che, alla riconnessione, trova il messaggio cambiato altrove in modo diverso; resta in sospeso finché l'utente sceglie se tenere la propria modifica o quella del Provider.
_Avoid_: collisione, divergenza

**Posta unificata**:
La vista che fonde la posta in arrivo di tutti gli Account.
_Avoid_: Inbox globale, posta combinata

**Da leggere**:
La prima sezione della posta in arrivo: le Conversazioni con almeno un messaggio non letto, anche se hanno una Stella (non letta vince sulla Stella). Mostra le tre più recenti; «Mostra tutti» apre l'elenco completo.
_Avoid_: Non letti, nuovi

**Contrassegnate**:
La seconda sezione della posta in arrivo di un Account e della Posta unificata: le Conversazioni lette con almeno un messaggio con Stella; una con la Stella e messaggi da leggere sta in Da leggere finché non è letta. Mostra le tre più recenti; «Mostra tutti» apre l'elenco completo. È solo il nome della sezione: il concetto resta la Stella.
_Avoid_: Preferiti, importanti, speciali

**Letti**:
La terza sezione della posta in arrivo: le Conversazioni lette e senza Stella, per intero. Ha un'intestazione solo se sopra c'è almeno un'altra sezione.
_Avoid_: Già letti, archivio

**Contatto**:
Una persona a cui l'utente può scrivere, suggerita durante la scrittura di un messaggio. Proviene dagli indirizzi visti nella posta dell'utente o dalla rubrica dell'Account sul Provider.
_Avoid_: Rubrica (è la fonte), destinatario (è un ruolo in un singolo messaggio)

### Organizzazione

**Etichetta**:
L'unico concetto con cui si organizzano i messaggi. Su Gmail un messaggio può avere molte Etichette; sui Provider basati su cartelle ne ha al massimo una, e assegnarla equivale a spostare il messaggio.
_Avoid_: Cartella, label, tag

**Etichetta automatica**:
Un'Etichetta per cui l'utente ha attivato l'Etichettatura automatica, con una descrizione facoltativa. Appartiene a un solo Account.
_Avoid_: Etichetta intelligente, smart label

**Etichettatura automatica**:
L'assegnazione, sul dispositivo, di un'Etichetta automatica ai messaggi nuovi dopo l'attivazione, al massimo una per messaggio e solo se non ne ha già una scelta dall'utente e non sono nello Spam o nel Cestino.
_Avoid_: Classificazione, smistamento automatico, tag automatici

**Ricerca**:
La ricerca nella posta, da un solo campo. Prima gira sul database locale con un indice full-text (parole che iniziano così, senza badare a maiuscole e accenti), restringendosi all'Account della vista da cui si apre; `da:`, `a:` e `oggetto:` (e `from:`, `to:`, `subject:`) cercano per mittente, destinatari e oggetto, le virgolette una frase esatta. Gli stessi operatori restringono per criteri, anche senza testo: `è:nonletto`, `è:stella`, `ha:allegato`, `dopo:AAAA-MM-GG` e `prima:AAAA-MM-GG` (giorni locali, estremi compresi), `account:nome` (parte dell'indirizzo; più nomi sono alternative); in inglese `is:unread`, `is:starred`, `has:attachment`, `after:`, `before:`. Ogni criterio guarda la Conversazione: basta un suo messaggio che lo soddisfi. Un operatore senza ancora il valore si ignora, uno con un valore che non capisce (`dopo:ieri`) resta testo. Una riga per Conversazione.
_Avoid_: Filtro, query

**Stella**:
Il segno che marca un messaggio come importante. Non è la stessa cosa di Posticipa.
_Avoid_: Preferito, flag, importante

**Spam**:
L'Etichetta di sistema dei messaggi indesiderati: su Gmail l'etichetta `SPAM`, sui Provider IMAP la cartella Junk, su Microsoft Posta indesiderata. Un messaggio Spam non compare nella posta in arrivo né in altre viste; spostarlo nello Spam da un altro client gli cambia Etichetta, non lo cancella.
_Avoid_: Junk, posta indesiderata

**Cestino**:
L'Etichetta di sistema dei messaggi eliminati: su Gmail l'etichetta `TRASH`, sui Provider IMAP la cartella Trash, su Microsoft Posta eliminata. Elimina vi sposta un messaggio; nel Cestino al posto di Archivia c'è Ripristina, al posto di Elimina c'è Elimina definitivamente, e sopra la lista c'è Svuota Cestino. Le sue sottocartelle non sono il Cestino.
_Avoid_: Spazzatura, eliminati

**Ripristina**:
L'Azione che riporta i messaggi di una Conversazione dal Cestino o da Posticipati alla posta in arrivo, sempre lì e non nella cartella d'origine. Si offre solo nel Cestino e in Posticipati, al posto di Archivia, con la stessa scorciatoia `e` e lo stesso Annulla.
_Avoid_: Recupera, annulla eliminazione

**Elimina definitivamente**:
L'Azione che cancella dal Provider i messaggi di una Conversazione che sono nel Cestino. Si offre solo nel Cestino, al posto di Elimina, con la stessa scorciatoia `#`. Chiede sempre conferma e non ha Annulla. Non è un'Azione configurabile: non c'è negli scorrimenti, nelle notifiche, nelle Regole e nella Sessione di smistamento. Un messaggio che intanto è uscito dal Cestino non si cancella.
_Avoid_: Cancella, distruggi, elimina per sempre

**Svuota Cestino**:
Il comando che cancella dal Provider tutti i messaggi che sono nel Cestino di un Account quando l'utente conferma, anche quelli più vecchi che Postino non mostra. Si offre solo nella vista del Cestino di un Account, quando contiene almeno una Conversazione. Chiede sempre conferma, non ha Annulla e vuole la connessione: non si mette in coda. Un messaggio arrivato dopo la conferma, ripristinato intanto o con un'Azione da mandare resta. Non è un'Azione su una Conversazione.
_Avoid_: Pulisci, elimina tutto

**Posticipa**:
Nascondere una Conversazione fino a un **momento di ritorno** scelto (Stasera, Domani, Lunedì o una data), dopo il quale torna nella posta in arrivo: da leggere, in cima alla lista, con il segno «Posticipata» e una notifica. I suoi messaggi escono dalla posta in arrivo anche sul Provider e attendono nell'Etichetta **Posticipati**, così tutti i dispositivi e la webmail restano d'accordo; nella webmail restano alla loro data. Una risposta arrivata prima la riporta subito. Si può posticipare solo una Conversazione che è nella posta in arrivo, o già posticipata per cambiarne il momento.
_Avoid_: Snooze, rimanda, sospendi

**Posticipati**:
L'Etichetta in cui un messaggio posticipato attende sul Provider fino al suo momento di ritorno. Nell'app è una vista fissa di ogni Account, non un'Etichetta che l'utente applica: il suo nome non si può dare a un'altra.
_Avoid_: Snoozed, in sospeso

**Conversazione**:
I messaggi di uno stesso scambio, sempre all'interno di un solo Account. Lo stesso scambio che raggiunge due Account sono due Conversazioni: nella Posta unificata compare due volte, ciascuna con il colore del proprio Account.
_Avoid_: Thread, discussione

**Bozza**:
Un messaggio non ancora inviato, salvato nella cartella Bozze del Provider del suo Account, così da poterlo riprendere su qualsiasi dispositivo o in un altro client. Appartiene a un solo Account; se viene modificata in due posti diversi nasce un Conflitto.

**Pannello del compositore**:
Dove si scrive un messaggio su desktop: un riquadro in basso a destra sopra la posta, che resta in uso. Tiene una sola Bozza alla volta e resta aperto cambiando pagina; si può ridurre a una barra con l'Oggetto o ingrandire a tutta la finestra. Si riduce da solo all'apertura di una Sessione di smistamento, o di una notifica se copre la posta. Su iOS e Android, e nella Sessione di smistamento, si scrive a tutta pagina.
_Avoid_: Finestra del compositore (è la finestra separata, non ancora possibile), popup, pop-out

**Citazione**:
Il messaggio originale riportato sotto il testo nuovo di un Rispondi o Inoltra: la riga «Il giorno <data>, <Nome> <email> ha scritto:» seguita dal corpo originale, modificabile nell'editor.
_Avoid_: Quote, testo citato (è la parte ripiegata di un messaggio ricevuto)

**Annulla invio**:
La breve attesa dopo Invia durante la quale l'utente può ritirare il messaggio e tornare a modificarlo; trascorsa l'attesa il messaggio parte anche se l'app è stata chiusa.
_Avoid_: Undo send, ripensamento

**Inviati**:
La cartella del Provider con i messaggi spediti dall'Account. Vi compare subito anche il messaggio in coda (Annulla invio, offline), con il suo stato, finché non è partito.
_Avoid_: Sent, posta inviata

**Coda d'uscita**:
La coda locale dei messaggi da inviare: ogni voce porta il MIME già costruito e il Message-ID; parte dopo l'attesa di Annulla invio, anche offline al ritorno della rete.
_Avoid_: Outbox, posta in uscita

**Invito**:
Un messaggio che propone un evento di calendario, a cui l'utente risponde Sì, Forse o No.
_Avoid_: Evento (è la cosa proposta), meeting

### Smistamento

**Sessione di smistamento**:
Una sessione concentrata in cui l'utente elabora le Conversazioni da leggere della posta in arrivo una alla volta, dalla più vecchia, usando le quattro Azioni configurabili a scorrimento. Mostra ogni Conversazione come una scheda; le schede sono quelle da leggere all'inizio, la posta che arriva dopo non si aggiunge. Dopo la stessa Azione (Archivia, Segna come letto, Stella, Elimina o la stessa Etichetta) applicata due volte allo stesso mittente propone, una volta sola per Sessione, di crearne una Regola già compilata; creata, la Regola si applica subito alle schede ancora da smistare, che escono dalla Sessione. Annulla le riporta in un solo passo, ma la Regola resta sul Provider.
_Avoid_: Triage, modalità smistamento

**Azione**:
Un'operazione su un messaggio (ad esempio Archivia, Elimina, Segna come letto, Stella, Posticipa) che l'utente associa alle quattro direzioni di scorrimento (sinistra e destra nella lista, tutte nella Sessione di smistamento) e, fino a due, ai pulsanti di una notifica di nuova posta. Di default sono Archivia a sinistra, Segna come letto a destra, Stella in alto ed Elimina in basso; nella notifica, Archivia e Segna come letto. Dalla notifica, che non può chiedere, Posticipa usa «Domani» (alle 08:00, o all'orario scelto nelle Impostazioni). Con un Codice di accesso il primo pulsante è «Copia codice» e il secondo la prima Azione scelta.
_Avoid_: Gesto, comando

**Codice di accesso**:
Il codice usa e getta (OTP) che un servizio manda per e-mail per completare un accesso o una verifica. Postino lo riconosce sul dispositivo, in italiano e in inglese, e solo quando non ha dubbi: un buono sconto, un numero d'ordine o due codici diversi nello stesso messaggio non lo sono. Si copia dalla notifica e dalla riga della lista entro un'ora dall'arrivo, dal messaggio aperto sempre; dopo la copia quel solo messaggio va nel Cestino, a meno che le Impostazioni del dispositivo dicano di no.
_Avoid_: OTP, password monouso, codice di verifica

**Regola**:
Una condizione sui messaggi in arrivo e le Azioni che il Provider applica automaticamente quando si verifica. Appartiene a un solo Account.
_Avoid_: Filtro, automazione

**Etichettatura automatica**:
L'assegnazione, decisa sul dispositivo, di un'Etichetta automatica a un messaggio appena arrivato in base al suo contenuto e agli esempi dell'Account; al massimo un'Etichetta per messaggio, e non avviene se il messaggio ha già un'Etichetta dell'utente o è nello Spam o nel Cestino. Differisce dalla Regola: la Regola ha una condizione esplicita ed è applicata dal Provider.
_Avoid_: Classificazione, smistamento automatico, filtro intelligente, categoria

**Etichetta automatica**:
Un'Etichetta per cui l'utente ha attivato l'Etichettatura automatica, con una descrizione facoltativa che ne spiega il significato. Non è una Regola: non ha una condizione esplicita e non la applica il Provider; la configurazione (attiva, descrizione) è un'Impostazione di Postino.
_Avoid_: Categoria

### Sicurezza

**Messaggio firmato**:
Un messaggio il cui mittente è dimostrato da una firma che Postino dell'utente ha potuto verificare.
_Avoid_: Messaggio certificato, messaggio autenticato

**Messaggio cifrato**:
Un messaggio leggibile solo da chi possiede la Chiave corrispondente.
_Avoid_: Criptato, messaggio protetto

**Chiave**:
Ciò che dimostra l'identità dell'utente e gli permette di leggere i Messaggi cifrati. Le Chiavi personali non lasciano mai il dispositivo su cui sono state importate.
_Avoid_: Certificato, password, chiave privata

### Preferenze

**Impostazioni di Postino**:
Le preferenze dell'utente: Azioni per scorrimento, colori e ordine degli Account, momenti di ritorno di Posticipa, mittenti fidati, configurazione delle Etichette automatiche e, cifrate, le credenziali degli Account. Seguono l'utente tra i dispositivi tramite lo Spazio di sincronizzazione, oppure si esportano in un file che l'utente conserva, salva o condivide come preferisce.
_Avoid_: Config, profilo

**Spazio di sincronizzazione**:
Lo spazio cloud dell'utente (Google Drive, Dropbox o un object storage S3), collegato alla voce "Sincronizza su…", in cui stanno le Impostazioni di Postino cifrate. Non è un Account: non ha posta, e rimuovere un Account non lo scollega. È un'Impostazione del dispositivo, al massimo uno alla volta; senza, le Impostazioni di Postino restano locali.
_Avoid_: Account di sincronizzazione, Account di backup, cloud

**Chiave di sincronizzazione**:
Il segreto con cui le Impostazioni di Postino sono cifrate nello Spazio di sincronizzazione. Passa da un dispositivo all'altro solo con l'Abbinamento, mai attraverso lo Spazio. Non è una Chiave: non identifica l'utente e non riguarda i Messaggi cifrati.
_Avoid_: Password di sincronizzazione, chiave di backup

**Abbinamento**:
Il passaggio della Chiave di sincronizzazione da un dispositivo che la possiede a uno nuovo, inquadrando un QR o digitando un codice. Un dispositivo non abbinato non legge né scrive le Impostazioni di Postino sincronizzate.
_Avoid_: Pairing, associazione, collegamento (si collega un Account o uno Spazio di sincronizzazione, si abbina un dispositivo)

**Impostazioni del dispositivo**:
Le preferenze che valgono solo per un dispositivo e non si sincronizzano tra dispositivi, a differenza delle Impostazioni di Postino. Ad esempio le Notifiche immediate, l'avvio al login, il tema, l'Observability e, per ogni Account, le Etichette che notificano la posta nuova (di default la sola posta in arrivo).

**Notifiche immediate**:
Su Android, la scelta di ricevere la posta nuova in tempo reale al prezzo di una notifica fissa e dell'esclusione dall'ottimizzazione batteria. Senza, la posta nuova si controlla circa ogni 15 minuti.

**Mittente fidato**:
Un mittente le cui immagini remote l'utente ha scelto di mostrare sempre. Fa parte delle Impostazioni di Postino.
_Avoid_: Whitelist, contatto sicuro

**Segnalazione di un problema**:
L'email che un utente manda all'autore di Postino con il log degli errori allegato, preparata da Postino al riavvio dopo un crash o su richiesta. L'utente la rilegge e decide se inviarla.
_Avoid_: Crash report, telemetria

**Observability**:
L'invio opt-in di errori, metriche tecniche e metriche d'uso a uno stack ospitato dall'autore, dalla v2. Non contiene mai contenuti di posta.
_Avoid_: Telemetria, analytics

## Relationships

- Un **Account** appartiene a un solo **Provider**
- Un **Provider** può ospitare molti **Account**
- Le **Etichette** appartengono a un **Account** e non sono mai condivise tra **Account**
- Un'**Etichetta automatica** appartiene a un **Account**, come ogni **Etichetta**; l'**Etichettatura automatica** impara solo dagli esempi di quell'**Account**
- Una **Conversazione** appartiene a un solo **Account**
- Una **Bozza** appartiene a un solo **Account**
- Il **Pannello del compositore** mostra al massimo una **Bozza**
- La **Posta unificata** mostra la posta in arrivo di tutti gli **Account**
- Nella posta in arrivo una **Conversazione** sta in una sola sezione fra **Da leggere**, **Contrassegnate** e **Letti**; quella aperta o selezionata resta nella sua finché il focus non passa altrove
- Una **Sessione di smistamento** applica le **Azioni** ai messaggi della posta in arrivo
