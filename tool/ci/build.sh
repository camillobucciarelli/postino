#!/usr/bin/env bash
# La Build nativa del Gate PR condiviso (camillobucciarelli/officina) per una piattaforma, senza segreti né firma.
# Uso: build.sh android|ios|macos|windows|linux
set -euo pipefail
cd "$(dirname "${BASH_SOURCE[0]}")/../.."

case "${1:?uso: build.sh android|ios|macos|windows|linux}" in
  android)
    # Both flavors (#345, ADR 0023): the APK from the site keeps the one-tap battery dialog, Google Play's does not.
    for flavor in site store; do
      flutter build apk --debug --flavor "$flavor"
      tool/release/battery_permission_check.sh "build/app/outputs/flutter-apk/app-$flavor-debug.apk" "$flavor"
    done
    # Never the debug keys on Play: without the upload key the store release stops at preStoreReleaseBuild, before
    # compiling. Its message, not only a failure, so a build broken for another reason does not pass here.
    if out=$(env -u ANDROID_KEYSTORE_PATH flutter build apk --release --flavor store 2>&1); then
      echo "::error::The store release was built without the upload key"
      exit 1
    fi
    grep -q 'A store release needs the upload key' <<< "$out" || { echo "$out"; exit 1; }
    ;;
  ios) flutter build ios --release --no-codesign ;;
  macos)
    # Firma ad hoc, quella del progetto senza Local.xcconfig.
    flutter build macos --release
    # The Mac App Store variant (#325, ADR 0021): its own Xcode target, so a Swift file added to the Runner only, or
    # Sparkle slipping back in, fails here and not at release time.
    flutter build macos --release --flavor store
    tool/release/store_bundle_check.sh build/macos/Build/Products/Release-store/Postino.app
    # Il motore HTML sul Mac (arm64, 256 KB di stack): il job `test` lo prova su Linux e `test-windows` su Windows.
    cd packages/litehtml_flutter
    flutter pub get
    flutter test
    test/native/stack_test.sh
    ;;
  windows)
    flutter build windows --release
    # Il runtime Visual C++ sta accanto all'exe: sul runner è installato, su un PC qualsiasi no.
    tool/release/windows_runtime_check.sh build/windows/x64/runner/Release
    ;;
  linux) flutter build linux --release ;;
  *)
    echo "Piattaforma sconosciuta: $1" >&2
    exit 2
    ;;
esac
