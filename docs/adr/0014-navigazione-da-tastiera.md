---
status: Accettato
date: 2026-10-30
---

# Navigazione da tastiera e scorciatoie

Frecce, Invio ed Esc sono sempre attivi; in più ci sono le scorciatoie a lettera singola in stile Gmail: **j**/**k** per la Conversazione successiva/precedente e una lettera per ogni azione (archivia, stella, rispondi…) man mano che le azioni arrivano (a partire da #37), nel registro unico delle scorciatoie introdotto da #54. Per ora non si possono disattivare: il backend è Gmail e chi lo usa conosce già questo schema.

Selezione = apertura. Nel layout a due riquadri (lista e Conversazione affiancate) muoversi nella lista con frecce o j/k apre subito la Conversazione: la riga evidenziata è sempre quella aperta, come in Apple Mail e Outlook. Nel layout a un riquadro (finestra stretta) le frecce spostano il focus nella lista, Invio apre, Esc torna alla lista.

## Alternative considerate

- **Solo frecce e modificatori ⌘/Ctrl** (stile Apple Mail): scartata, chi viene da Gmail si aspetta le lettere.
- **Lettere con un'impostazione per disattivarle**: scartata per ora (un'impostazione in più senza un bisogno reale); si aggiunge se le attivazioni accidentali diventano un problema.
- **Cursore separato dall'apertura, Invio per aprire**: due stati di evidenziazione da distinguere a colpo d'occhio. Scartata.
- **Apertura immediata, segna come letto dopo una permanenza**: un timer e un caso speciale rispetto all'apertura col clic. Scartata.

## Conseguenze

- I tasti a lettera singola vanno ignorati quando il focus è in un campo di testo (composizione, ricerca).
- **c** apre una nuova composizione (#35) dall'Account aperto, altrimenti dal primo per posizione. Vale anche nella Ricerca, nelle sezioni e nella Conversazione aperta da sola (#492): lì la composizione si apre sopra la pagina, che alla chiusura è ancora al suo posto. Nella Sessione di smistamento **c** non fa nulla. Nella composizione Tab va da Da ad A, Cc, Ccn, Oggetto e all'editor; i pulsanti dei formati vengono dopo l'editor, che lascia passare Tab (i formati hanno le loro scorciatoie Cmd+B, I, U, Shift+X, K). Gli allegati, con «Rimuovi», vengono per ultimi (#492): sullo schermo restano tra Oggetto e l'editor, dove li legge anche lo screen reader, ma per Tab editor e formati sono un blocco solo e scrivere viene prima di togliere un file. Esc chiude la composizione come una Conversazione.
- **p** apre «Segnala un problema» (#117): una Bozza all'autore col log, o la condivisione di sistema senza Account. Ignorata in un campo di testo come le altre lettere. Oltre che nella Posta vale nella Ricerca, nelle sezioni, nella Conversazione aperta da sola e nella Sessione di smistamento (#492), con la Bozza sopra la pagina.
- **r**, **a** e **f** (#37) rispondono, rispondono a tutti (all'ultimo messaggio non scritto dall'Account, o all'ultimo se sono tutti suoi, #371) e inoltrano l'ultimo messaggio della Conversazione aperta: aprono la composizione con la Citazione, come i pulsanti in fondo alla Conversazione; il menu di ogni messaggio fa lo stesso su quel messaggio.
- Scorrere la lista con la tastiera nel layout a due riquadri segna come lette le Conversazioni attraversate, esattamente come aprirle col clic: l'apertura passa da `SyncEngine.openConversation`, che le segna lette subito (anche offline) e accoda la modifica per il Provider.
- Con una selezione di testo attiva nella Conversazione (un solo `SelectionArea`, #69) j/k e Cmd/Ctrl+B funzionano ancora: una selezione non è un campo di testo. Esc annulla prima la selezione, il secondo Esc chiude la Conversazione.
- **Ordine di Tab** (#401): la barra viene prima del corpo a ogni larghezza (drawer, barra della lista, righe, FAB «Scrivi», maniglia «Larghezza lista»); nel layout a un riquadro la lista coperta dalla Conversazione non prende il focus.
- **Maniglia «Larghezza lista»**: col focus, sinistra e destra cambiano la larghezza, Inizio e Fine vanno ai limiti e Invio torna alla larghezza iniziale (#492), come il doppio clic. Lo screen reader ha aumenta, diminuisci e l'azione «Torna alla larghezza iniziale».
- **#** nel Cestino (#378) è Elimina definitivamente, sulla riga col focus o sulla Conversazione aperta. Apre una conferma: il focus parte da «Annulla», quindi Invio subito dopo **#** annulla e chiude, come Esc; Tab porta a «Elimina». Un tasto tenuto premuto da prima non risponde alla conferma. Dopo Annulla il focus torna da dove era partito. Dopo la conferma va alla riga successiva, o si apre la Conversazione successiva. Fuori dal Cestino **#** resta Elimina.
- **Svuota Cestino** (#378) non ha scorciatoia. Il pulsante è una fermata di Tab prima della lista. La conferma parte da «Annulla», come per **#**, e Annulla o Esc ridanno il focus al pulsante. Dopo la conferma il pulsante è disabilitato e le righe possono sparire tutte: il focus resta in quel punto sopra la lista, che non è una fermata di Tab, così le scorciatoie funzionano ancora e Tab riparte da lì.
- **/** (#205) apre la ricerca dalla vista della Posta, nell'Account di quella vista (in tutti dalla Posta unificata), e dentro la ricerca porta il focus nel campo. Nel campo Esc lo svuota e il secondo Esc chiude la ricerca; Freccia giù porta al primo risultato, dove frecce e j/k si muovono e Invio apre. Le lettere singole non agiscono mentre il focus è nel campo.
- **b** (#443) apre il selettore di Posticipa sulla riga col focus, sulla Conversazione aperta o sulla scheda della Sessione. Nel selettore il focus parte dalla prima scelta, le frecce lo spostano, Invio sceglie ed Esc chiude senza fare nulla; poi il focus torna da dove era partito.
- **y** (#466) copia il Codice di accesso della riga col focus, finché la riga lo offre, o l'ultimo della Conversazione aperta, e poi elimina il messaggio come il pulsante. Senza un codice non fa nulla. Il pulsante nella riga non prende il focus: la riga resta una sola fermata di Tab, e lo screen reader ha la stessa azione tra quelle della riga.
- **Sessione di smistamento** (#442): le frecce eseguono l'Azione della loro direzione, **e**, **#**, **s**, Maiusc+I e **l** fanno la loro sulla scheda, **r** risponde subito, **j** salta, **z** annulla l'ultima (una scheda alla volta, fino alla prima), Invio apre la Conversazione ed Esc esce. Un tasto tenuto premuto vale una sola Azione. Il banner «Crea una Regola per questo mittente?» (#447) non prende il focus: sta prima della scheda nell'ordine di Tab, e chiuso lo restituisce alla scheda. Il suo foglio parte da «Annulla», Esc lo chiude e nessuna scorciatoia della Sessione agisce sotto.
