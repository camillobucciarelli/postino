---
status: Accettato
date: 2026-10-27
updated: 2026-12-24
---

# Rendering delle email: litehtml su tutte le piattaforme, WebView solo per "Vedi originale"

I corpi HTML dei messaggi sono resi da **litehtml** (`packages/litehtml_flutter`, #383) su tutte e 5 le piattaforme: un solo percorso di codice, nessuna vista nativa e nessun JavaScript per costruzione. litehtml analizza e impagina; il testo si misura e si disegna con il motore di Flutter. Come gira e con quali limiti è nell'[ADR 0025](0025-litehtml-sull-isolate-ui.md).

`flutter_widget_from_html` (0.17.x), il motore di prima, resta solo come **ripiego**: si usa quando litehtml rifiuta il documento (troppo grande, troppo annidato, layout troppo costoso). Le modifiche all'HTML che servono solo a lui stanno in `fwfh_html.dart` e litehtml non le riceve.

Su iOS, Android e macOS l'azione "Vedi originale" apre il corpo in `webview_flutter` con JavaScript disabilitato, CSP con `img-src` limitato e link intercettati tramite `onNavigationRequest`.

```mermaid
flowchart LR
  A[Corpo HTML] --> B[prepareHtml<br/>pulizia e blocco remoto]
  B --> C{litehtml<br/>lo accetta?}
  C -- sì --> D[Picture + selezione + Semantics]
  C -- no --> E[adaptForFwfh] --> F[flutter_widget_from_html]
  A -. "Vedi originale" .-> G[WebView senza JavaScript]
```

## Regole di layout

Il riferimento è Chrome: a parità di larghezza un'email deve avere le stesse colonne, gli stessi allineamenti e circa la stessa altezza.

- Il layout usa la larghezza della colonna di lettura, e le media query vedono quella: su telefono vale la versione per telefono del mittente.
- Se il contenuto non ci sta (larghezze fisse), si impagina alla larghezza che chiede e si riduce in scala fino alla colonna. Niente testo tagliato e niente scorrimento laterale. Oltre 10 volte la colonna non si leggerebbe più nulla: passa al ripiego.
- La dimensione del testo scelta nel sistema ingrandisce solo il testo, sempre con litehtml. Le parole restano intere, come in Chrome; si spezzano solo se intere farebbero sbordare l'email, così la riduzione in scala non annulla l'ingrandimento.
- L'interlinea dell'app vale per i corpi senza tabelle; un'email impaginata a tabelle usa quella del browser.
- Una differenza da Chrome si corregge in litehtml (`PATCH postino`, elenco in `third_party/litehtml/VERSION`), non riscrivendo l'HTML del mittente.

## Regole di privacy e sicurezza

- Le immagini remote sono bloccate di default. Un Banner propone "Mostra immagini" (solo per questo messaggio) oppure "Sempre da questo mittente" (elenco dei mittenti fidati, salvato nelle Impostazioni di Postino). La regola vale anche per gli sfondi CSS e per l'attributo `background`; `cid:` e gli altri schemi non si caricano mai. La card ricontrolla ogni indirizzo prima di caricarlo.
- I link si aprono sempre nel browser di sistema. Se il testo visibile del link mostra un dominio diverso da quello reale di destinazione, un Dialog mostra prima il dominio reale.

## Tema scuro

I corpi HTML stanno su un "cartoncino" chiaro con angoli arrotondati dentro la UI scura; i corpi in testo semplice seguono il tema.

## Alternative considerate

- **`flutter_widget_from_html` come motore principale** (la scelta del 2026-10-27): ignora `<style>`, media query e molte larghezze di tabella; le newsletter uscivano con colonne sbagliate e servivano sempre nuove riscritture dell'HTML.
- **WebView ovunque** (`webview_flutter` su mobile/macOS + `webview_win_floating` su Windows/Linux): la vista nativa è sovrapposta alla finestra Flutter, non si può ritagliare né coprire con Dialog o BottomSheet, e si comporta male dentro uno scroll.
- **`flutter_inappwebview`**: non supporta Linux e la release stabile è ferma dal 2024-10.
- **`webview_cef`**: binari CEF pesanti e progetto ancora giovane.
- **Abbandonare Linux**: rinuncia a una piattaforma per risolvere un problema di rendering.
- **Proxy per le immagini remote**: scartato perché non c'è un backend (ADR 0001).
- **Inversione automatica dei colori**: scartata perché rovina loghi e colori di brand.

## Conseguenze

- litehtml è vendorizzato con patch nostre: un aggiornamento va riportato a mano e le patch vanno riprovate.
- Non è un browser: `box-shadow`, animazioni, `grid` e i font remoti (`@font-face`) non si vedono.
- Un'email molto più larga della colonna resta leggibile solo in piccolo.
- Il ripiego ha una fedeltà minore, ma mostra sempre il testo.
- Su Windows e Linux, per ora, "Vedi originale" non esiste.
