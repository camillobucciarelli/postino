#!/bin/bash
# Fails unless the merged manifest of an APK or AAB declares REQUEST_IGNORE_BATTERY_OPTIMIZATIONS as its flavor wants (#345,
# ADR 0023): the APK from the site does (the system's one-tap dialog), the Google Play variant does not (Play allows
# that permission only to apps whose core function Doze breaks).
# An AAB's manifest is protobuf: aapt2 reads it once the base module is laid out as an APK (manifest and resources.pb).
# Usage: battery_permission_check.sh <apk|aab> site|store
set -euo pipefail
apk=${1:?usage: battery_permission_check.sh <apk|aab> site|store}
flavor=${2:?usage: battery_permission_check.sh <apk|aab> site|store}
: "${ANDROID_HOME:?}"
case "$flavor" in
  site) want=yes ;;
  store) want=no ;;
  *) echo "::error::Unknown flavor $flavor" >&2; exit 1 ;;
esac

aapt2=$(ls "$ANDROID_HOME"/build-tools/*/aapt2 2>/dev/null | sort -V | tail -n 1 || true)
test -n "$aapt2" || { echo "::error::No aapt2 in $ANDROID_HOME/build-tools" >&2; exit 1; }
manifest=$apk
if [[ $apk == *.aab ]]; then
  tmp=$(mktemp -d)
  trap 'rm -rf "$tmp"' EXIT
  unzip -p "$apk" base/manifest/AndroidManifest.xml > "$tmp/AndroidManifest.xml"
  unzip -p "$apk" base/resources.pb > "$tmp/resources.pb"
  (cd "$tmp" && zip -q base.apk AndroidManifest.xml resources.pb)
  manifest=$tmp/base.apk
fi
# Read first: a failing aapt2 stops here instead of looking like a manifest without the permission.
permissions=$("$aapt2" dump permissions "$manifest")
if grep -q "name='android.permission.REQUEST_IGNORE_BATTERY_OPTIMIZATIONS'" <<< "$permissions"; then have=yes; else have=no; fi
[ "$have" = "$want" ] || {
  echo "::error::$apk ($flavor): REQUEST_IGNORE_BATTERY_OPTIMIZATIONS declared: $have, expected $want" >&2
  exit 1
}
