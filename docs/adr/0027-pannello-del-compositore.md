---
status: Accettato
date: 2027-01-02
---

# Su desktop si scrive in un pannello, non in una finestra separata

Chi scrive un messaggio vuole leggerne e cercarne altri nel frattempo (#425). Decisione del proprietario: su macOS, Windows e Linux il compositore è un **pannello** sopra la posta, nella stessa finestra. La finestra vera arriva quando l'API di Flutter è stabile: #425 resta aperta per quella. iOS e Android non cambiano.

## Perché non una finestra adesso

- **API ufficiale di Flutter** (`widgets/_window.dart`): in 3.50.4 è interna, si attiva solo sul canale `master` e il suo codice dice di non usarla in produzione. Con quella le finestre condividono isolate, database e `SyncEngine`: è la strada da prendere quando sarà pubblica.
- **`desktop_multi_window`** (0.3.1): un motore Flutter per finestra. Database, `SyncEngine` e dipendenze non sono condivisi e vanno raggiunti con messaggi, e i plugin si registrano a mano su tre piattaforme. Scartata.

## Decisione

```
Navigator esterno (radice) ── dialoghi, foglio delle Regole, menu: coprono tutto
└─ PostinoPanelLayout
   ├─ pagine: il Navigator di Routefly (Posta, Ricerca, sezioni, Impostazioni)
   └─ pannello: ComposerView, o la sua barra
```

- **Sopra le pagine.** `ComposerPanelHost` sta nel `builder` dell'app: il pannello sopravvive a ogni navigazione. Quale Bozza è aperta lo sa `ComposerPanel`, fuori dai widget.
- **Un solo punto decide.** `openComposer` sceglie tra pannello e pagina; tutti gli ingressi passano da lì. La Sessione di smistamento tiene il compositore a tutta pagina, perché ne aspetta l'esito. L'indirizzo di una Bozza su desktop apre il pannello e torna alla lista.
- **Non modale.** Nessuna barriera: le pagine restano in uso. Solo ingrandito, o sotto i 900 px dove riempie la finestra, toglie le pagine dal focus e dallo screen reader.
- **Una Bozza alla volta.** Un altro messaggio prima aspetta l'ultimo salvataggio del primo. Se riesce, l'avviso «Bozza salvata» offre «Riapri»; se non riesce il primo resta aperto e lo dice, e il secondo non si apre.
- **Un solo compositore.** La Sessione di smistamento, che apre il suo sopra la pagina, chiude prima la Bozza del pannello: l'avviso è «Bozza salvata» senza «Riapri», che ne aprirebbe un secondo. Al contrario, una Bozza che si apre nel pannello (l'avviso di un invio non riuscito), o un'altra sopra la Sessione (Annulla invio), prende il posto del compositore della Sessione per la stessa strada: prima i file in copia e l'ultimo salvataggio, poi l'avviso. Se non si salva resta aperto e lo dice, e l'altra non si apre. Per la Sessione è come averlo chiuso: la scheda resta. Tutte le vie passano da `openComposer` e, su desktop, da `ComposerPanel`, che conosce la Bozza nel pannello e quella sopra la Sessione.
- **Fa posto.** La Sessione di smistamento, quando si apre, riduce il pannello alla barra. Una notifica toccata lo riduce solo se nasconde le pagine. In entrambi i casi il focus va alla pagina.
- **Una pagina nascosta non è sullo schermo.** Ingrandito, o sotto i 900 px, il pannello copre la Conversazione: un messaggio che arriva resta non letto e viene notificato, finché la Conversazione non si rivede.
- **Misure.** 560×600, a 16 dal bordo. Si stringe fino a 400 per lasciare libera la lista, larga come l'utente la vede ora, accanto alla barra laterale, aperta o chiusa (`PostinoPanelSide`); se non basta, «Scrivi» sale sopra il pannello. Limite accettato: nella finestra più bassa un avviso può coprirlo per qualche secondo (il tasto **c** funziona) e con il testo ingrandito può toccare la barra della lista. Si abbassa per lasciare libere le azioni della Conversazione e lo spazio di un avviso: a 900×600 resta tutto raggiungibile.

## Conseguenze

- Su desktop `Navigator.of(context, rootNavigator: true)` e l'overlay radice sono quelli sopra il pannello. Un dialogo, un menu o un selettore del design system li usa da solo (`PostinoPanelScope`); una route aperta dall'app sopra una pagina resta sotto il pannello.
- `ModalRoute.isCurrent` di una pagina non vede un dialogo aperto nel Navigator esterno: chi lo chiede usa `PostinoPanelScope.inFront`. Chi deve sapere se è sullo schermo usa anche `PostinoPanelScope.hiddenOf`: un dialogo lascia leggere la pagina, il pannello che la nasconde no.
- Un dialogo nel Navigator esterno non se ne va da solo con la pagina che l'ha aperto, come faceva nello stesso Navigator: lo lega `PostinoPageBound`. La route esterna non si chiude mai, nemmeno se un dialogo chiude due volte.
- Il Navigator delle pagine tiene Tab al suo interno: il passaggio tra pagine e pannello è in `PostinoPanelTraversal` (ADR 0014).
- Con la finestra vera, `openComposer` avrà un terzo esito e il pannello potrà restare come scelta o sparire.
