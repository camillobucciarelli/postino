---
status: Accettato
date: 2026-10-27
---

# Motore di sincronizzazione: IDLE come segnale, API per i dati

Finché l'app è aperta (mobile in primo piano, desktop aperto o nella tray) ogni Account tiene una connessione IMAP IDLE sulla posta in arrivo, usata solo come segnale "è cambiato qualcosa". I dati si scaricano poi in modo incrementale: tramite API nativa (Gmail history dall'ultimo historyId, delta query di Microsoft Graph) oppure con IMAP CONDSTORE/QRESYNC per gli Account IMAP. Un polling ogni 60 secondi gira sempre, anche con IDLE sano, perché IDLE vede solo la posta in arrivo e non le Bozze o altre cartelle cambiate da un altro client; la sincronizzazione parte anche alla ripresa dell'app e con il pull-to-refresh. Senza backend (ADR 0001) è l'unico modo di avere posta nuova in tempo quasi reale.

Gli scope OAuth si allargano di conseguenza: per Gmail `https://mail.google.com/` (al posto di `gmail.modify`), per Microsoft `IMAP.AccessAsUser.All` in aggiunta a `Mail.ReadWrite` e `Mail.Send`, perché IDLE passa da IMAP.

Eccezione per la v1 (decisione dell'owner sull'issue [#179](https://github.com/camillobucciarelli/postino/issues/179)): per gli Account Microsoft personali si chiedono solo `openid email offline_access User.Read Mail.ReadWrite Mail.Send`, **senza** `IMAP.AccessAsUser.All`. Microsoft sincronizza con il solo polling ogni 60 secondi, senza segnale IDLE; se servirà, lo scope si aggiunge con un nuovo consenso. Gli stessi scope valgono per gli Account Microsoft di lavoro o scuola (Microsoft 365, issue [#313](https://github.com/camillobucciarelli/postino/issues/313)): un solo consenso sull'endpoint `common`.

La coda offline conserva intenti idempotenti (per esempio "assicurati che sia archiviato"), non operazioni. Ogni intento in coda salva anche il valore che il messaggio aveva quando è stato accodato; più intenti sullo stesso attributo dello stesso messaggio si fondono, vince l'ultimo. Al replay, se il Provider ha ancora quel valore (o già il valore voluto) l'intento si applica; se ha un valore diverso, cioè è stato modificato altrove, nasce un Conflitto: l'intento resta sospeso finché l'utente sceglie se tenere la propria modifica o quella del Provider. L'intento viene scartato in silenzio solo se il messaggio di destinazione non esiste più (Elimina quindi non genera mai Conflitti); i messaggi in coda si riconoscono dal Message-ID. Oltre ai Conflitti, all'utente si mostrano solo un invio fallito e lo stato della sincronizzazione ([#251](https://github.com/camillobucciarelli/postino/issues/251)): una riga sotto la barra della lista dice se è in corso, quando è riuscita l'ultima volta, se l'ultima non è riuscita (finché una successiva riesce) o se il dispositivo è offline. Lo stato è per Account, tenuto in memoria (non nel database); la Posta unificata lo riassume. Un `OfflineFailure` con il dispositivo online è un intoppo finché non si ripete tre volte di fila: da lì è «Aggiornamento non riuscito», non «Offline». I singoli intenti scartati restano invisibili.

**Elimina definitivamente** (issue [#378](https://github.com/camillobucciarelli/postino/issues/378)) è un intento sullo stesso attributo di Archivia, Elimina e Ripristina (la posizione), con il valore `deleted`: si fonde con loro. Non si può annullare, quindi nel dubbio non cancella nulla: un messaggio rimasto nel Cestino va bene, uno cancellato per errore no.

- Si cancella solo un messaggio che in quel momento è nel Cestino del Provider. Se è altrove non si cancella nulla: l'intento si scarta in silenzio, senza Conflitto, e qui il messaggio torna visibile dove si trova.
- Se l'intento contiene anche un Elimina mai partito, il messaggio sul Provider è ancora dov'era prima: il replay lo sposta nel Cestino e poi lo cancella. Questo vale solo se nessuna scrittura dell'intento può essere arrivata. Per saperlo ogni intento ha un segno (`attempted`), salvato subito prima di ogni scrittura che sposta il messaggio. Il segno resta quando gli intenti si fondono e dopo un riavvio, e si toglie quando il Provider risponde. Gli intenti già in coda all'aggiornamento (v26) lo hanno.
- Con il segno, o con un intento forzato, il messaggio può essere stato ripristinato altrove. Se non è nel Cestino, l'intento diventa un Elimina normale prima di ogni invio: anche se la risposta si perde o l'app si chiude, i tentativi successivi fanno solo Elimina. Il messaggio resta nel Cestino, visibile, e l'utente può confermare di nuovo.
- Su Gmail e Microsoft un id sparito è un messaggio sparito, perché l'id non cambia quando il messaggio si sposta.
- Su IMAP l'id cambia a ogni spostamento. Un id del Cestino con la stessa UIDVALIDITY, ma senza il suo UID, è un messaggio sparito. Negli altri casi si cerca il Message-ID solo nel Cestino, e si cancella solo se c'è un messaggio solo. Se non ce n'è nessuno, o ce n'è più d'uno, non si cancella nulla e il messaggio ricompare con la sincronizzazione.
- Una cartella che il server IMAP rifiuta di aprire non vuol dire che il messaggio è sparito. Se il rifiuto è temporaneo l'intento resta in coda, altrimenti si scarta e il messaggio si rivede.
- Finché l'intento è in coda il messaggio conserva qui l'Etichetta Cestino e nessuna vista o ricerca lo mostra. Se il Provider rifiuta, l'intento si scarta e il messaggio si rivede.
- Dopo questo intento nessun'altra Azione cambia la posizione del messaggio, e l'Annulla di un Elimina precedente non ha più effetto. Il replay lo manda prima degli altri, perché un'Etichetta che è una cartella può togliere il messaggio dal Cestino.

Resta un limite: Gmail e Microsoft non hanno una cancellazione condizionata (Graph non documenta `If-Match` per `permanentDelete`). Un messaggio ripristinato altrove nell'istante tra la lettura e la cancellazione si perde.

**Svuota Cestino** (issue [#378](https://github.com/camillobucciarelli/postino/issues/378)) non è un intento: serve la connessione, e se si interrompe non riparte da solo. Vale lo stesso principio: nel dubbio il messaggio resta nel Cestino.

- Alla conferma si leggono dal Provider gli id di tutto il Cestino, oltre i 90 giorni e senza le sottocartelle. Solo quelli si possono cancellare: un messaggio che arriva dopo resta. La lettura non aspetta la fine di una sincronizzazione in corso: su IMAP usa una connessione sua, aperta e chiusa apposta, e su Microsoft passa davanti alle richieste in attesa. Se il server rifiuta la connessione in più, lo svuotamento fallisce e non aspetta. Su Gmail e Microsoft l'elenco arriva a pagine, quindi un messaggio finito nel Cestino mentre si leggono (o durante un'attesa per il limite di richieste) può entrarci.
- Poi parte la coda offline. Un Elimina non ancora mandato, anche nella sua finestra di Annulla, fa parte di ciò che l'utente ha confermato: diventa un Elimina definitivamente e ne segue le regole, segno `attempted` compreso. Quei messaggi non entrano mai nei blocchi descritti sotto. Se lo svuotamento finisce senza averli mandati, tornano un Elimina normale, con il loro segno: si rivedono nel Cestino e nessuna sincronizzazione li cancella senza una nuova conferma. Se il messaggio era già nel Cestino del Provider non resta nulla in coda. Un Elimina definitivamente chiesto dall'utente, prima o durante, resta com'è.
- Si cancella a blocchi (500 id su Gmail, 20 su Microsoft, 200 su IMAP). Subito prima di ogni blocco si rilegge il Cestino e si guarda la coda: si salta un messaggio che non c'è più, che ha un intento sulla posizione o su un'Etichetta, o un Conflitto, o su cui l'utente ha agito dopo la conferma (un'Azione, anche dalle notifiche, il suo Annulla, un Conflitto chiuso, una Regola applicata da qui alla posta già arrivata, anche se era ancora in corso alla conferma), in qualunque Etichetta fosse. Su IMAP uno spostamento cambia l'id, quindi vale anche il Message-ID, letto prima che l'Azione cambi qualcosa; se il messaggio non ne ha uno, restano tutti quelli del Cestino che non ne hanno. Su IMAP una UIDVALIDITY diversa ferma tutto.
- Dopo un'attesa per il limite di richieste il blocco si controlla di nuovo: non si ripete mai una cancellazione alla cieca.
- Ogni blocco è un turno della coda dell'Account: una sincronizzazione passa tra due blocchi, mai durante, quindi non riporta ciò che è stato cancellato. Il cursore non cambia. Qui spariscono solo i messaggi che il Provider ha cancellato, con i corpi, l'indice di ricerca e gli intenti.
- «Cestino svuotato» si dice solo se una lettura finale non trova più nulla di ciò che c'era alla conferma, nemmeno un Elimina non ancora mandato arrivato intanto nel Cestino con un altro id (su IMAP si riconosce dal Message-ID). In ogni altro caso (rete, limite, rifiuto, messaggio con un'Azione ancora in coda) «Il Cestino non è del tutto vuoto. Riprova.»
- Su IMAP senza UIDPLUS si usa un `EXPUNGE` semplice, che cancella tutto ciò che ha `\Deleted`: prima si toglie il segno a tutti i messaggi del Cestino, poi si fa l'ultimo controllo e si segna solo il blocco. Vale anche per Elimina definitivamente di un messaggio solo. Se il server rifiuta, si toglie anche ai nostri.

Vale il limite di sopra: tra il controllo e la cancellazione di un blocco resta un istante. Su IMAP, se la connessione cade tra il segno `\Deleted` e l'`EXPUNGE`, il segno resta sul server. Se l'app viene chiusa a forza durante lo svuotamento, gli Elimina già diventati Elimina definitivamente restano tali, e partono alla sincronizzazione successiva: l'utente li aveva confermati.

Quando un Provider rifiuta l'accesso a un Account (password cambiata, accesso revocato), l'Account diventa **Da ricollegare**: la sua sincronizzazione si ferma da sola, la posta resta leggibile e la coda attende. Un Banner nella sua posta in arrivo e un punto nell'AccountSwitcher portano ad accedere di nuovo.

## Molte cartelle IMAP (issue [#427](https://github.com/camillobucciarelli/postino/issues/427))

Su IMAP la sincronizzazione incrementale apre una cartella alla volta: da una a quattro richieste per ogni cartella, anche senza novità. Con circa 100 cartelle e 100 ms di latenza supera i 25 secondi che Postino usa del tempo dato da iOS in background, e una sincronizzazione interrotta non salvava nulla. Due regole:

1. **Le cartelle invariate non si aprono.** Se il server annuncia LIST-STATUS (RFC 5819) e QRESYNC, un solo `LIST` dà UIDVALIDITY, UIDNEXT e HIGHESTMODSEQ di ogni cartella: si aprono la posta in arrivo e le cartelle cambiate. Serve QRESYNC perché solo lì una cancellazione cambia HIGHESTMODSEQ (RFC 7162). Gli altri server aprono ogni cartella come prima. Vale su tutte le piattaforme.
2. **Con un tempo limite si salva ciò che si è letto.** Solo nel task in background di iOS: prima la posta in arrivo, sempre per intero, poi le Etichette con notifiche, poi le altre. Cinque secondi prima della fine la lettura si ferma, il batch parziale si salva e notifica, e il cursore lascia le cartelle non lette com'erano: le legge la sincronizzazione successiva.

In un batch parziale le cancellazioni aspettano la sincronizzazione successiva: il messaggio può essere stato spostato in una cartella non ancora letta, e sparirebbe per un po'. Fino ad allora resta dov'era, anche se la copia nuova è già arrivata. Una risposta di cui non c'è stato il tempo di cercare la Conversazione sul server va dove dice la posta già salvata sul dispositivo, e si scarica di nuovo la volta dopo per il controllo.

Resta un limite: la posta in arrivo si salva solo tutta insieme. Se i suoi messaggi nuovi, con gli allegati, non si scaricano in tempo, quel passaggio in background non salva nulla, come prima.

## Alternative considerate

- **In background solo la posta in arrivo e le Etichette con notifiche**: le altre cartelle non si aggiornerebbero mai in background, anche quando il tempo basta. Scartata.
- **Più connessioni IMAP in parallelo per le cartelle**: i server limitano le connessioni per account. Scartata; il rilevamento immediato nelle Etichette (#414) può averne bisogno.

- **Gmail push con `users.watch` + Pub/Sub**: serve un server o credenziali del servizio Pub/Sub distribuite dentro l'app. Scartata.
- **Notifiche di modifica di Microsoft Graph**: richiedono un webhook HTTPS pubblico. Scartata (ADR 0001).
- **Solo polling**: scope più stretti, ma fino a 60 secondi di ritardo sulla posta nuova.
- **Notificare ogni azione scartata al replay**: rumore per l'utente, che non può farci nulla.

## Conseguenze

- La schermata di consenso mostra scope più ampi.
- Due connessioni per ogni Account Google (IDLE + API); per Microsoft in v1 solo le chiamate a Graph, senza IDLE.
- Il comportamento in background su mobile non cambia (ADR 0001).
