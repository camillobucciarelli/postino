---
status: Accettato
date: 2026-10-27
updated: 2026-12-25
---

# Regole sul Provider, non sul dispositivo

Le Regole si creano e si eseguono sul Provider, mai sul dispositivo: filtri Gmail tramite API, regole della posta in arrivo di Outlook tramite Microsoft Graph, Sieve tramite ManageSieve per gli Account IMAP il cui server lo supporta. Gli Account IMAP senza Sieve non hanno Regole. Così le Regole funzionano anche a tutti i dispositivi spenti (senza backend, ADR 0001, nessun altro posto potrebbe eseguirle), e webmail e notifiche concordano con ciò che l'app mostra.

Il sottoinsieme comune a tutti i Provider, e quindi l'unico offerto, è: condizioni **da**, **a**, **oggetto contiene**, **ha allegato**; azioni **applica Etichetta**, **archivia**, **stella**, **segna come letto**, **elimina**.

Microsoft Graph non ha un'azione «stella» nelle regole della posta in arrivo: su Outlook la Stella è l'unica eccezione, la mette Postino quando sincronizza, e l'interfaccia lo dice (#445).

Il permesso si chiede con un consenso incrementale alla prima creazione, modifica o cancellazione, non al collegamento dell'Account: `gmail.settings.filters` per Gmail, `MailboxSettings.ReadWrite` per Microsoft. Su Gmail l'elenco si legge con lo scope della posta che l'Account ha già. Il consenso richiede anche i permessi già concessi, così non toglie quelli di Drive (ADR 0019).

**Regole che Postino non sa esprimere.** Un filtro fatto altrove che esce dal sottoinsieme anche in un solo punto (una ricerca con OR, un inoltro, due Etichette, un campo che Postino non conosce) si mostra in sola lettura, sotto «Modificabili solo in Gmail». Postino non lo modifica né lo cancella: riscriverlo ne perderebbe una parte.

**Modifica.** L'API di Gmail non modifica un filtro: Postino crea il nuovo e poi cancella il vecchio. Se la cancellazione non riesce restano due Regole, e Postino lo dice. L'ordine inverso potrebbe lasciare l'utente senza nessuna delle due.

**Posta già arrivata.** Il Provider applica una Regola solo alla posta nuova. A richiesta, e una volta sola, Postino applica le Azioni ai messaggi che sono nella posta in arrivo, dopo una conferma con il loro numero esatto. Non è una Regola locale: nulla resta attivo sul dispositivo.

**Offline.** Il dispositivo tiene l'ultimo elenco letto nel database cifrato, fuori dalle Impostazioni sincronizzate, e lo mostra in sola lettura. Nessuna scrittura va in coda: una Regola salvata in ritardo si scontrerebbe con le modifiche fatte altrove. La copia si cancella con l'Account.

## Alternative considerate

- **`gmail.settings.basic`**: copre anche firme, risponditore, inoltri e delegati, che Postino non tocca. Resta il ripiego se la schermata di consenso di Google non ammette `gmail.settings.filters`.
- **Regole locali sul dispositivo**: si applicano solo quando un dispositivo sincronizza, la notifica può partire prima dello spostamento, la webmail diverge. Scartata.
- **Provider, con ripiego locale per IMAP senza Sieve**: due motori con comportamenti diversi sotto la stessa interfaccia. Scartata: meglio nessuna Regola che Regole inaffidabili.

## Conseguenze

- Google e Microsoft mostrano una seconda schermata di consenso alla prima modifica di una Regola; chi non usa le Regole non la vede.
- Lo scope `gmail.settings.filters` entra nella verifica Google dell'app (#42).
- Le Regole offerte sono solo quelle che tutti i Provider sanno esprimere.
- Alcuni Account IMAP non hanno la funzione.
