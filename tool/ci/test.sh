#!/usr/bin/env bash
# I test del Gate PR condiviso (camillobucciarelli/officina): riceve `--exclude-tags golden` oppure `--tags golden`
# e lo passa a `flutter test`. Gira su Linux, macOS e Windows (Git Bash).
set -euo pipefail
cd "$(dirname "${BASH_SOURCE[0]}")/../.."
tool/ci/linux_deps.sh

if [ "${CI:-}" = true ]; then
  # I test `imap` avviano GreenMail (jar fissato e verificato, scaricato in .dart_tool/greenmail) con Java 17: in CI un
  # Java mancante li fa fallire invece di saltarli.
  export POSTINO_REQUIRE_IMAP_SERVER=1
  export JAVA_HOME="${JAVA_HOME_17_X64:-${JAVA_HOME_17_arm64:-${JAVA_HOME:-}}}"
  # Il jar una volta sola e con più tentativi: se manca, ogni file di test lo scarica per conto suo e Maven Central
  # risponde 429. Il checksum lo verifica test/support/greenmail_server.dart, da cui viene la versione.
  if [ "$*" != '--tags golden' ]; then
    v=$(sed -n "s/^const greenmailVersion = '\(.*\)';.*/\1/p" test/support/greenmail_server.dart)
    jar="greenmail-standalone-$v.jar"
    curl -fsSL --retry 6 --retry-all-errors --max-time 120 --create-dirs -o ".dart_tool/greenmail/$jar" \
      "https://repo1.maven.org/maven2/com/icegreen/greenmail-standalone/$v/$jar"
  fi
fi

# Di suo flutter lascia liberi due core: su un runner da 3 o 4 vuol dire uno o due file alla volta.
jobs=$(nproc 2> /dev/null || sysctl -n hw.ncpu)
# Un fallimento non ferma i passi seguenti, così una PR li vede in un colpo solo.
rc=0
flutter test --concurrency="$jobs" --test-randomize-ordering-seed=random "$@" || rc=$?
# 79 vuol dire nessun test trovato: il Gate PR lo accetta per le app senza golden, ma Postino li ha.
[ "$rc" -ne 79 ] || rc=1

# Motore HTML (#383): i test compilano la libreria nativa per l'host. Non ha golden.
if [ "$*" != '--tags golden' ]; then
  cd packages/litehtml_flutter
  flutter pub get
  flutter test --test-randomize-ordering-seed=random || rc=$?
  # I limiti di annidamento reggono su 256 KB di stack (ADR 0025); su x86_64 il caso peggiore (126 flex annidati) sta
  # in 384 KB, e su Linux i thread ne hanno 8 MB. Su Windows no: lo script vuole clang e pthread.
  case "$(uname -s)" in
    Linux) STACK_KB=384 test/native/stack_test.sh || rc=$? ;;
    Darwin) test/native/stack_test.sh || rc=$? ;;
  esac
fi
exit "$rc"
