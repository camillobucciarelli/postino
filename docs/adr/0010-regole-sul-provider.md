---
status: Accettato
date: 2026-10-27
updated: 2027-01-02
---

# Regole sul Provider, non sul dispositivo

Le Regole si creano e si eseguono sul Provider, mai sul dispositivo: filtri Gmail tramite API, regole della posta in arrivo di Outlook tramite Microsoft Graph, Sieve tramite ManageSieve per gli Account IMAP il cui server lo supporta. Gli Account IMAP senza Sieve non hanno Regole. Così le Regole funzionano anche a tutti i dispositivi spenti (senza backend, ADR 0001, nessun altro posto potrebbe eseguirle), e webmail e notifiche concordano con ciò che l'app mostra.

Il sottoinsieme comune a tutti i Provider, e quindi l'unico offerto, è: condizioni **da**, **a**, **oggetto contiene**, **ha allegato**; azioni **applica Etichetta**, **archivia**, **stella**, **segna come letto**, **elimina**.

Microsoft Graph non ha un'azione «stella» nelle regole della posta in arrivo: su Outlook la Stella è l'unica eccezione, la mette Postino quando sincronizza, e l'interfaccia lo dice (#445). La Regola assegna al messaggio la categoria «Postino: Stella»; il primo Postino che sincronizza mette il contrassegno e toglie quella categoria con una sola scrittura condizionata, così la Stella arriva una volta sola e chi la toglie non la rivede. Le altre categorie del messaggio restano.

Il permesso si chiede con un consenso incrementale alla prima creazione, modifica o cancellazione, non al collegamento dell'Account: `gmail.settings.filters` per Gmail, `MailboxSettings.ReadWrite` per Microsoft. Su Gmail l'elenco si legge con lo scope della posta che l'Account ha già; Microsoft chiede il permesso anche per leggere, quindi lì la pagina delle Regole lo spiega e lo chiede con «Consenti», mai da sola. Il consenso richiede anche i permessi già concessi, così non toglie quelli di Drive (ADR 0019).

**Regole che Postino non sa esprimere.** Un filtro fatto altrove che esce dal sottoinsieme anche in un solo punto (una ricerca con OR, un inoltro, due Etichette, un campo che Postino non conosce) si mostra in sola lettura, sotto «Modificabili solo in Gmail» (o «in Outlook», dove ci stanno anche le regole disattivate). Postino non lo modifica né lo cancella: riscriverlo ne perderebbe una parte.

**Modifica.** L'API di Gmail non modifica un filtro: Postino crea il nuovo e poi cancella il vecchio. Se la cancellazione non riesce restano due Regole, e Postino lo dice. L'ordine inverso potrebbe lasciare l'utente senza nessuna delle due.

Outlook invece modifica una regola sul posto: conserva la posizione e «Interrompi l'elaborazione». Una Regola nuova va in fondo; se una precedente attiva interrompe le altre, il modulo avvisa.

**Etichetta e Archivia su Outlook.** L'Etichetta è una cartella e sposta già il messaggio fuori dalla posta in arrivo: le due azioni si escludono e il modulo lo spiega. Un dominio si scrive sempre con la «@», perché Outlook cerca un testo contenuto nell'indirizzo.

**Posta già arrivata.** Il Provider applica una Regola solo alla posta nuova. A richiesta, e una volta sola, Postino applica le Azioni ai messaggi che sono nella posta in arrivo, dopo una conferma con il loro numero esatto. Non è una Regola locale: nulla resta attivo sul dispositivo.

Una Regola creata dalla Sessione di smistamento (#447) vale subito solo per le schede ancora da smistare, con il loro numero esatto prima di «Crea». Lì non si chiede al Provider di applicarla: Postino fa su quelle Conversazioni le sue Azioni, che passano dalla coda (ADR 0008) e si annullano in un solo passo. Annulla non cancella la Regola, e un messaggio lo dice. Se il foglio si chiude mentre salva, la Regola conta ma nessuna scheda si muove, e un messaggio dice com'è andata. L'Oggetto si confronta come fa il Provider: parole intere e di seguito su Gmail, testo contenuto su Outlook e con Sieve.

**Sieve (#446).** Su un Account IMAP le Regole stanno tutte in uno script, `postino`, scritto con ManageSieve (RFC 5804) da un client nostro.

- *Connessione.* Postino prova il server IMAP, porta 4190, con le credenziali della posta. La password parte solo dopo STARTTLS e con un certificato valido: nessuna impostazione permette altro, e un rinvio a un altro server (`REFERRAL`) non si segue. Password, script e testi del server non finiscono nei log né nelle Segnalazioni di un problema.
- *Server a mano.* Se il servizio è altrove, server e porta si scrivono nella pagina Regole. Restano nel database cifrato di questo dispositivo e si cancellano con l'Account. Non stanno con le credenziali, che viaggiano tra i dispositivi (ADR 0019): un altro dispositivo li chiede di nuovo.
- *Chi non ha il servizio* non ha Regole, e la pagina dice perché: servizio assente, non cifrato, certificato non valido, rinvio, accesso rifiutato. iCloud non lo offre, quindi lì la voce Regole non c'è.
- *Script altrui.* Il server ne esegue uno solo. Se è di un altro programma, la prima Regola chiede conferma; poi Postino vi aggiunge solo `include :personal :optional "postino";`, con il suo `require` se manca, dopo i `require` e prima degli altri comandi, perché uno `stop` altrui non lo salti. Il resto del testo resta identico. Annullando non si scrive nulla. Senza uno script attivo Postino attiva il suo, ancora senza la Regola nuova: così una Regola data per fallita, e poi abbandonata, non parte più tardi insieme a un'altra.
- *Il richiamo resta* anche quando si eliminano tutte le Regole, e se la creazione fallisce dopo la conferma: senza lo script, o con uno vuoto, non fa nulla.
- *Richiamo sparito.* Se un altro programma riscrive o cambia lo script attivo, la pagina dice che le Regole non sono attive e offre «Riattiva». Mai da sola, e con la stessa conferma se lo script attivo è altrui. Se il richiamo non si può aggiungere, dice perché (manca `include`, o lo script altrui non si legge) e che le Regole già scritte non sono attive. Una Regola scritta che il server poi non attiva non vale come creata: Postino chiede di riattivare.
- *Regole fatte altrove.* Una sola riga in sola lettura: Postino non le interpreta. Uno script `postino` cambiato da altri non si sovrascrive mai.
- *Scritture insieme.* Su un dispositivo le scritture di un Account vanno una alla volta. Postino rilegge gli script prima di ogni scrittura, ma il protocollo non ha scritture condizionali: resta una finestra breve in cui due modifiche insieme si sovrascrivono.
- *Estensioni.* Ha allegato chiede `mime` e `foreverypart`; Stella e Segna come letto `imap4flags`; Etichetta, Archivia ed Elimina `fileinto`; il richiamo `include`. Ciò che il server non ha si vede disattivato, con il motivo.
- *Etichetta e Archivia* si escludono come su Outlook: l'Etichetta è una cartella. La Stella la mette il server. Due Regole che spostano lo stesso messaggio in cartelle diverse ne lasciano una copia in ciascuna.
- *Maiuscole.* Sieve considera uguali maiuscole e minuscole solo per le lettere ASCII: «città» non trova «CITTÀ». Postino confronta allo stesso modo la posta già arrivata e le schede della Sessione di smistamento.
- *Sessione di smistamento.* Propone una Regola solo se il server la sa eseguire; lo chiede alla prima occasione, una volta per avvio.

**Offline.** Il dispositivo tiene l'ultimo elenco letto nel database cifrato, fuori dalle Impostazioni sincronizzate, e lo mostra in sola lettura. Nessuna scrittura va in coda: una Regola salvata in ritardo si scontrerebbe con le modifiche fatte altrove. La copia si cancella con l'Account.

## Alternative considerate

- **`gmail.settings.basic`**: copre anche firme, risponditore, inoltri e delegati, che Postino non tocca. Resta il ripiego se la schermata di consenso di Google non ammette `gmail.settings.filters`.
- **Regole locali sul dispositivo**: si applicano solo quando un dispositivo sincronizza, la notifica può partire prima dello spostamento, la webmail diverge. Scartata.
- **Provider, con ripiego locale per IMAP senza Sieve**: due motori con comportamenti diversi sotto la stessa interfaccia. Scartata: meglio nessuna Regola che Regole inaffidabili.

## Conseguenze

- Google mostra una seconda schermata di consenso alla prima modifica di una Regola, Microsoft già per vederle; chi non usa le Regole non la vede.
- Lo scope `gmail.settings.filters` entra nella verifica Google dell'app (#42).
- `MailboxSettings.ReadWrite` va aggiunto ai permessi delegati della registrazione su Microsoft Entra ID.
- Le Regole offerte sono solo quelle che tutti i Provider sanno esprimere.
- Alcuni Account IMAP non hanno la funzione.
