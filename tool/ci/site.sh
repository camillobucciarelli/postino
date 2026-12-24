#!/usr/bin/env bash
# Il sito completo in build/site, con le chiavi del bucket come percorsi: le pagine compilate da site/build.py, logo e
# favicon da assets/brand e la guida per gli invitati. Lo usano release.yml, i controlli e la pipeline di release
# condivisa (camillobucciarelli/officina#7), che sostituisce __VERSION__ e __BUILD__.
# Uso: site.sh
set -euo pipefail
cd "$(dirname "${BASH_SOURCE[0]}")/../.."

rm -rf build/site
python3 site/build.py build/site
mkdir -p build/site/brand build/site/guida
cp assets/brand/icon.svg assets/brand/icon-small.svg build/site/brand/
cp docs/guida-invitati/index.html build/site/guida/index.html
