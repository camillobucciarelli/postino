#!/usr/bin/env bash
# Il sito completo in build/site, con le chiavi del bucket come percorsi: site/, logo e favicon da assets/brand e la
# guida per gli invitati. È lo script che la pipeline di release condivisa (camillobucciarelli/officina#7) esegue prima
# di pubblicare; __VERSION__ e __BUILD__ li sostituisce lei. Finché c'è release.yml di Postino, che carica gli stessi
# file da sé, lo usa solo site_test.sh.
# Uso: site.sh
set -euo pipefail
cd "$(dirname "${BASH_SOURCE[0]}")/../.."

rm -rf build/site
mkdir -p build/site/brand build/site/guida
cp -R site/. build/site/
cp assets/brand/icon.svg assets/brand/icon-small.svg build/site/brand/
cp docs/guida-invitati/index.html build/site/guida/index.html
