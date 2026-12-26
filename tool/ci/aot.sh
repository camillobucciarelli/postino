#!/usr/bin/env bash
# Il codice Dart compilato come nella release (AOT, Linux x64), senza la parte nativa: trova in una PR i crash del
# compilatore che analyze e test non vedono (#471). Le variabili servono: senza client id un ramo intero sparisce.
set -euo pipefail
cd "$(dirname "${BASH_SOURCE[0]}")/../.."

uscita=$(mktemp -d)
trap 'rm -rf "$uscita"' EXIT
# `flutter assemble` le vuole in base64, separate da virgole.
variabili=$(jq -r '. + {APP_VERSION: "1.0.0", APP_BUILD: "1", APP_CHANNEL: "beta"}
  | to_entries | map("\(.key)=\(.value)" | @base64) | join(",")' .env.dart.define.example.json)
flutter assemble --output="$uscita" -dTargetPlatform=linux-x64 -dBuildMode=release -dTargetFile=lib/main.dart \
  -dTreeShakeIcons=true --dart-define="$variabili" aot_elf_release
