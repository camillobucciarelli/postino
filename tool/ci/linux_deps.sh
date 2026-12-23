#!/usr/bin/env bash
# Su un runner Linux installa i pacchetti che servono ai native assets per l'host (`flutter test`, `dart run`): l'hook
# di cnativeapi cerca GTK 3, X11 e Xi con pkg-config, litehtml vuole clang. Altrove non fa niente.
set -euo pipefail
[ "${CI:-}" = true ] && [ "$(uname -s)" = Linux ] || exit 0
sudo apt-get update -q
# Solo questi, non tutti quelli di `flutter build linux`: con un mirror apt lento il job `test` arriva al timeout.
sudo apt-get install -y -q --no-install-recommends clang pkg-config libgtk-3-dev libx11-dev libxi-dev
