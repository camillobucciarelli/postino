#!/usr/bin/env bash
# Prova di site.sh: niente resti di una build precedente, e in build/site c'è ogni file che una pagina o sito.css
# nomina, tranne quelli dell'app, che pubblica la release.
set -euo pipefail
cd "$(dirname "${BASH_SOURCE[0]}")/../.."

mkdir -p build/site
touch build/site/resto.html
tool/ci/site.sh
cd build/site
[ ! -e resto.html ] || { echo "resta un file della build precedente"; exit 1; }

ok=1
n=0
while IFS=: read -r page url; do
  url=${url%%#*}
  case $url in '' | https:* | mailto:* | */latest/Postino.* | */beta-latest/Postino.* | *__VERSION__*) continue ;; esac
  n=$((n + 1))
  [ -f "$(dirname "$page")/$url" ] || { echo "$page: manca $url"; ok=0; }
done < <(
  grep -roE '(href|src)="[^"]*"' --include='*.html' . | sed -E 's/:[a-z]+="(.*)"$/:\1/'
  grep -roE 'url\([^)]*\)' --include='*.css' . | sed -E 's/:url\("?([^")]*)"?\)$/:\1/'
)
[ "$n" -gt 0 ] || { echo "nessun link letto"; exit 1; }
[ "$ok" = 1 ] || exit 1
echo "site.sh ok"
