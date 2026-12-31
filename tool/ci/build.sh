#!/usr/bin/env bash
# La Build nativa del Gate PR condiviso (camillobucciarelli/officina) per una piattaforma, senza segreti né firma: è la
# build della release, con gli script di officina allo stesso commit di release.yml, più i controlli solo di Postino.
# Uso: build.sh android|ios|macos|windows|linux
set -euo pipefail
cd "$(dirname "${BASH_SOURCE[0]}")/../.."
piattaforma=${1:?uso: build.sh android|ios|macos|windows|linux}

tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
sha=$(sed -n 's|.*/officina/.github/workflows/release.yml@\([0-9a-f]\{40\}\) .*|\1|p' .github/workflows/release.yml)
[ -n "$sha" ] || { echo "::error::release.yml non nomina officina a un commit"; exit 1; }
git init -q "$tmp/officina"
git -C "$tmp/officina" fetch -q --depth 1 https://github.com/camillobucciarelli/officina.git "$sha"
git -C "$tmp/officina" checkout -q FETCH_HEAD
script=$tmp/officina/script/release

# Ciò che nella release arriva dal tag e dalle impostazioni del repo.
versione=$(sed -n 's/^version: *//p' pubspec.yaml | tr -d '\r')
export VERSION=${versione%+*} BUILD=${versione#*+} CHANNEL=beta
export PUBLIC=$VERSION-beta.$BUILD APP=Postino SITE_URL=https://postino.camillobucciarelli.dev APPLE_TEAM_ID=0000000000
ENV_DART_DEFINE=$(cat .env.dart.define.example.json)
export ENV_DART_DEFINE
export GITHUB_ENV=${GITHUB_ENV:-/dev/null} # fuori da Actions

case "$piattaforma" in
  android)
    # Both flavors (#345, ADR 0023): the APK from the site keeps the one-tap battery dialog, Google Play's does not.
    "$script/android_build.sh" site "$tmp/android"
    tool/ci/battery_permission_check.sh "$tmp/android/site.apk" site
    "$script/android_build.sh" store "$tmp/android"
    tool/ci/battery_permission_check.sh "$tmp/android/store.aab" store
    ;;
  ios) "$script/ios_build.sh" ;;
  macos)
    "$script/macos_build.sh" site
    # The Mac App Store variant (#325, ADR 0021): its own Xcode target, so a Swift file added to the Runner only, or
    # Sparkle slipping back in, fails here and not at release time.
    "$script/macos_build.sh" store
    app=build/macos/Build/Products/Release-store/Postino.app
    "$script/store_bundle_check.sh" "$app"
    # officina checks the privacy manifests it finds; these three must be there (ADR 0021).
    for manifest in Resources/PrivacyInfo.xcprivacy Frameworks/{sqlcipher4,cnativeapi}.framework/Resources/PrivacyInfo.xcprivacy; do
      [ -f "$app/Contents/$manifest" ] || { echo "::error::Manca $manifest nella variante Store"; exit 1; }
    done
    ;;
  windows | linux) "$script/desktop_build.sh" "$piattaforma" "$tmp/desktop" ;;
  *)
    echo "Piattaforma sconosciuta: $piattaforma" >&2
    exit 2
    ;;
esac
