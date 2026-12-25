# Sito di Postino

Sorgente di https://postino.camillobucciarelli.dev. Pagine statiche, nessuna dipendenza: `build.py` (Python 3, solo libreria standard) mette i
frammenti di `content/<lingua>/` nella cornice comune `layout.html`.

```bash
tool/ci/site.sh                  # -> build/site, con brand/ e guida/
tool/ci/download_check.sh        # compila e controlla link, lingue, risorse esterne, HTML
python3 -m http.server 4173 --directory build/site
```

I siti di Postino, Custode e Copista hanno la stessa struttura: testata (Funzioni, Guide, Privacy, Supporto, lingua,
Scarica), piè di pagina, `guides/`, `support.html`, `privacy.html`, `download.html`. `build.py` è identico in Postino e
Copista: una modifica va fatta in tutti e due.

## Regole

- **Ogni link interno nomina un file `.html`**: R2 non serve l'indice di una cartella. Nei frammenti si scrive
  `"@/download.html"` (dalla radice della lingua), `"~/img/x.png"` (dalla radice del sito) e `"@guide:<slug>"`.
- **Il download non passa mai da GitHub**: i pulsanti portano a `download.html`, che nomina i file sul nostro dominio. Su
  GitHub si va solo per il codice sorgente, la licenza e le segnalazioni.
- **Nessuna richiesta a terzi e nessuno stile nel testo HTML.** L'unico script è `site.js`: ricorda la lingua scelta (nel
  browser) e alla prima visita della home apre quella del browser. Il menu della lingua funziona anche senza.
- **I segnaposto (`__VERSION__`, `__BUILD__`) stanno solo nelle pagine di download**: li sostituisce `site.yml` di officina, che al push
  pubblica solo le pagine senza. Le altre escono con una release o avviando `Site` a mano.
- **Stesso percorso in ogni lingua**: italiano alla radice, inglese in `en/`. Il menu porta alla stessa pagina.
- **Le etichette dell'app si prendono dall'app**: `@ui:<chiave>` diventa il testo tradotto dell'interfaccia. Una chiave che
  non esiste ferma la compilazione.
- **Le pagine `beta/` non si collegano** finché non esce la prima beta: fino ad allora rispondono 404.
- **Colori, raggi e misure sono i token del design system** (`lib/design_system/tokens`), in testa a `sito.css`.
- `guida/index.html` è la Guida per gli invitati (`docs/guida-invitati/`): l'app la apre, il suo indirizzo non cambia.

## Aggiungere una guida

1. In `site.json`, nell'elenco `guides`, aggiungi lo slug (inglese, uguale in ogni lingua) con titolo, riassunto e, se il
   titolo è lungo, un titolo breve per l'indice.
2. Scrivi `content/<lingua>/guides/<slug>.html` per ogni lingua. Classi disponibili, uguali nei tre siti: `lead`,
   `pills` e `pill`, `steps` (ogni `<li>`: un `<p>` con il titolo e un `<p>` con il testo), `callout`, `callout callout-warn`,
   `chip`, `facts`, `keys`, `link-list`.
3. Compila e controlla.
