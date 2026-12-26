## Agent skills

### Issue tracker

Issue e spec stanno su GitHub Issues (CLI `gh`). See `docs/agents/issue-tracker.md`.

### Triage labels

Le sette label canoniche, con il nome di default. See `docs/agents/triage-labels.md`.

### Domain docs

Single-context: `GLOSSARY.md` nella root e ADR in `docs/adr/`. See `docs/agents/domain.md`.

### External peers

Modalità `auto` (adapter Claude/Codex scelto dall'host, effort high). See `docs/agents/cross-model.json`.

### Struttura del codice

Un file, una responsabilità; SOLID; clean architecture (ADR 0006) con le regole di import verificate da `test/architecture_test.dart`. Le regole prevalgono su "meno file possibile". See `docs/agents/struttura-codice.md`.

### Merge delle PR

Una PR si unisce solo se tutti i check *richiesti* (`pr-ok`, GitGuardian) sono verdi sull'ultimo commit (nessuno fallito o in attesa). `ci.yml` chiama il Gate PR condiviso di [officina](https://github.com/camillobucciarelli/officina#gate-pr-pryml), fissato a un commit: `gate / controlli` (formato di ogni file Dart, codegen committato, analyze), `gate / test (n/3)` e `gate / test-windows (n/3)` (test senza golden, in 3 parti parallele: `tool/ci/test.sh` dà a ogni parte un file su tre), `gate / golden` (tag `golden`, su `macos-26`; `test.sh` gli passa solo i file che nominano `golden_grid.dart` o `tags: 'golden'`, quindi un test golden deve stare in un file così; lì girano anche i test di `packages/litehtml_flutter` sul Mac), `gate / sicurezza` (osv-scanner, gitleaks) e `gate / build (<piattaforma>)` per le cinque piattaforme. Le build native girano solo se la PR tocca `android/`, `ios/`, `macos/`, `linux/`, `windows/`, `packages/`, `tool/ci/`, `.github/workflows/`, `pubspec.yaml`, `pubspec.lock` o `.fvmrc`; su `main` girano sempre. `gate / build (macos)` compila le due varianti (DMG e Mac App Store) solo per arm64 nelle PR e universali su `main` (lo decide officina): un errore solo x86_64 si vede dopo il merge. Il job `aot` (solo PR, `tool/ci/aot.sh`) compila il codice Dart come nella release per Linux x64, senza la parte nativa: trova i crash del compilatore che analyze e test non vedono. `tool/ci/build.sh` compila con gli script di release di officina, allo stesso commit di `release.yml`: ciò che passa qui è ciò che compila la release, senza chiavi. I pacchetti apt per `controlli` e `test` si dichiarano in `ci.yml` (`linux-packages`) e li installa officina: mai `apt-get` in `tool/ci/`. Quello che è proprio di Postino sta in `tool/ci/` (`codegen.sh`, `test.sh`, `aot.sh`, `build.sh`, `site.sh` e i controlli di sito, guida e permesso batteria); il job `script` ne esegue i self-test su `macos-26`. `pr-ok` è verde solo se nessuno di questi job è fallito o annullato; un job saltato vale come verde. I runner sono hosted (repo pubblico: minuti gratis), quindi girano anche le PR da fork, senza segreti né chiavi; GitHub esegue al massimo 5 job macOS hosted insieme. Nessun workflow usa un runner self-hosted. La release (`release.yml`, a mano, canale `beta` o `release`) e il sito (`site.yml`) sono quelli condivisi di [officina](https://github.com/camillobucciarelli/officina#release-releaseyml): le regole, le variabili e i segreti sono nel suo README, `release.yml` resta identico al suo esempio. Sulle PR `ci.yml` parte a ogni push e una run nuova cancella quella superata. I golden di `test/design_system` sono di riferimento per l'immagine `macos-26` del job `golden`: un altro Mac disegna fino allo 0,3% dei pixel in modo diverso. Per rigenerarli c'è `update-goldens.yml` (`workflow_dispatch`, `commit` acceso sul branch della PR); il suo commit non avvia `ci.yml`, quindi poi chiudi e riapri la PR o fai un altro push. Il cancello di Codex (#246) è stato rimosso: la review di Codex resta un controllo, ma non blocca più la CI. La regola è imposta anche da un ruleset su `main`.

### Review prima del push

Prima di aprire una PR o di pushare su una PR esegui la skill `supermatt:code-review` rispetto a `origin/main` con il peer di `docs/agents/cross-model.json` e correggi i finding fondati: ogni finding di Codex su GitHub costa un giro push/review/CI. Dopo ogni push su PR pronta commenta `@codex review` (Codex resta il controllo finale).

### Mutation test

Workflow `mutation.yml` (runner hosted `ubuntu-latest`) ogni notte (al più 600 mutanti) e a mano sull'intera `lib/`, mai sulle PR; in locale `fvm dart run tool/mutation/run.dart --base=origin/main`. See `docs/agents/mutation-test.md`.

### Accessibilità

Ogni ticket che crea o modifica componenti UI include nei criteri di accettazione le etichette semantiche per lo screen reader e la navigazione da tastiera secondo `docs/adr/0014-navigazione-da-tastiera.md`, verificate in QA con VoiceOver su macOS. Contrasto WCAG 2.2 AA e testo fino al 200% seguono le regole del design system (#53).

### Design system

La fonte di verità è il codice in `lib/design_system/`; l'artefatto Claude Design https://claude.ai/artifact/NHTah8veqH7f9q2BbEcBKs lo rispecchia, non lo guida. Ogni PR che cambia token o componenti del design system aggiorna anche l'artefatto, oppure scrive nel corpo della PR «Artefatto da aggiornare» con l'elenco dei valori. Un valore non va mai duplicato con un secondo nome: riusa il token esistente (#264).
