#!/usr/bin/env bash
# Rigenera tutto il codice generato. Il Gate PR lo esegue e fallisce se il risultato non è committato.
set -euo pipefail
cd "$(dirname "${BASH_SOURCE[0]}")/../.."
tool/ci/linux_deps.sh
dart run tool/ci/routefly.dart
dart run slang
dart run build_runner build
# drift scrive righe non formattate; il Gate PR vuole formattato ogni file Dart, anche generato.
dart format lib
