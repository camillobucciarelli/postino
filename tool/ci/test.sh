#!/usr/bin/env bash
# I test del Gate PR condiviso (camillobucciarelli/officina): riceve `--exclude-tags golden` oppure `--tags golden`
# e lo passa a `flutter test`. Gira su Linux, macOS e Windows (Git Bash).
# Con TEST_SHARDS maggiore di 1 (input `test-shards` del gate) esegue solo la parte TEST_SHARD (da 1).
set -euo pipefail
cd "$(dirname "${BASH_SOURCE[0]}")/../.."

if [ "${CI:-}" = true ]; then
  # I test `imap` avviano GreenMail (jar fissato e verificato, scaricato in .dart_tool/greenmail) con Java 17: in CI un
  # Java mancante li fa fallire invece di saltarli.
  export POSTINO_REQUIRE_IMAP_SERVER=1
  export JAVA_HOME="${JAVA_HOME_17_X64:-${JAVA_HOME_17_arm64:-${JAVA_HOME:-}}}"
  # Su Linux i pacchetti dovecot-* li installa il gate (`linux-packages` di ci.yml): se mancano il test fallisce. Altrove
  # Dovecot non c'è, e si salta.
  [ "$(uname -s)" != Linux ] || export POSTINO_REQUIRE_DOVECOT=1
  # Il jar una volta sola: se manca, ogni file di test lo scarica per conto suo. Prima dal mirror di Google, poi da
  # Maven Central, che agli IP dei runner risponde spesso 429, anche per minuti. Il checksum lo verifica
  # test/support/greenmail_server.dart, da cui viene la versione.
  if [ "$*" != '--tags golden' ]; then
    v=$(sed -n "s/^const greenmailVersion = '\(.*\)';.*/\1/p" test/support/greenmail_server.dart)
    jar="greenmail-standalone-$v.jar"
    scarica() {
      curl -fsSL --retry "$1" --retry-all-errors --max-time 120 --create-dirs -o ".dart_tool/greenmail/$jar" \
        "$2/com/icegreen/greenmail-standalone/$v/$jar"
    }
    scarica 3 https://maven-central.storage-download.googleapis.com/maven2 || scarica 6 https://repo1.maven.org/maven2
  fi
fi

shard=${TEST_SHARD:-1}
shards=${TEST_SHARDS:-1}
# Quali file: `flutter test` compila ogni file che riceve, anche se poi i tag ne scartano tutti i test.
if [ "$*" = '--tags golden' ]; then
  # Solo i file che hanno test con il tag: lo mettono `testComponentGoldens` (test/support/golden_grid.dart) o il test
  # stesso. Un test con il tag in un file che non nomina né l'uno né l'altro non girerebbe in nessun job.
  files=$(git grep -lE "golden_grid\.dart|tags: 'golden'" -- 'test/*_test.dart')
elif [ "$shards" -gt 1 ]; then
  # Un file ogni $shards dall'elenco ordinato: ogni file sta in una parte sola.
  files=$(git ls-files -- 'test/*_test.dart' | sort | awk -v n="$shards" -v s="$shard" '(NR - 1) % n == s - 1')
else
  files=
fi
[ -z "$files" ] || echo "$(wc -l <<< "$files" | tr -d ' ') file di test"

# Di suo flutter lascia liberi due core: su un runner da 3 o 4 vuol dire uno o due file alla volta.
jobs=$(nproc 2> /dev/null || sysctl -n hw.ncpu)
# Un fallimento non ferma i passi seguenti, così una PR li vede in un colpo solo.
rc=0
# shellcheck disable=SC2086 # un percorso per parola: nessuno contiene spazi
flutter test --concurrency="$jobs" --test-randomize-ordering-seed=random "$@" $files || rc=$?

# Motore HTML (#383): i test compilano la libreria nativa per l'host. Una volta per sistema: nella prima parte di `test`
# (Linux) e di `test-windows`, e insieme ai golden, l'unico job di test sul Mac (arm64, 256 KB di stack).
if [ "$shard" -eq 1 ]; then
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
# 79 vuol dire nessun test trovato: il Gate PR lo accetta per le app senza golden, ma Postino li ha.
[ "$rc" -ne 79 ] || rc=1
exit "$rc"
