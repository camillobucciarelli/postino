#!/bin/bash
# Self-check of download_check.sh, run by ci.yml: the real site, built by tool/ci/site.sh, passes, and each kind of slip
# fails: something loaded from a third party (link, script, inline style, srcset, single-quoted attribute, @import), a
# download through GitHub's releases, a link to a missing file (relative or absolute on the site's host), an external
# link without its rel, another page of an allowed host, a mail link other than the guide's privacy contact, wrong lang,
# missing page or menu entry in the other language, lost download or footer link, missing font or license, lost Open
# Graph meta or og.png, a placeholder on a page published as it is, a link to the beta page, broken markup, a #fragment
# with no such id, an <img> without alt or size, a file in img/ or icone/ of an unexpected type, an icon that loads or
# runs something, and the same slips in the guide; while a fragment to an existing id, a decorative image, another PNG,
# another clean icon and the known HTML5 tags pass.
set -euo pipefail
cd "$(dirname "$0")/../.."
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
site=$tmp/built
guide=$site/guida/index.html
tool/ci/site.sh > /dev/null
cp -R build/site "$site"

tool/ci/download_check.sh "$site" > /dev/null || { echo "the real site should pass"; exit 1; }
# Each case checks its own copy of the site; a few run at a time, because one takes some seconds.
n=0
pids=()
settle() { # waits for the running cases; one that failed has said why
  local pid bad=0
  for pid in ${pids[@]+"${pids[@]}"}; do wait "$pid" || bad=1; done
  pids=()
  [ "$bad" = 0 ] || exit 1
}
start() {
  n=$((n + 1))
  "$@" &
  pids+=($!)
  [ ${#pids[@]} -lt 8 ] || settle
}
fails() { start fails_case "$tmp/$n" "$@"; }
passes() { start passes_case "$tmp/$n" "$@"; }
slip() { # <copy of the site> <what> <file in the site, or "guide"> <sed on it, "rm", or "cp:<site file>" to add it as a copy of that>
  cp -R "$site" "$1"
  local file=$3
  [ "$file" != guide ] || file=guida/index.html
  if [ "$4" = rm ]; then rm "$1/$file"; elif [ "${4#cp:}" != "$4" ]; then cp "$site/${4#cp:}" "$1/$file"; else
    sed -E "$4" "$site/$file" > "$1/$file"
    if cmp -s "$site/$file" "$1/$file"; then echo "the sed of '$2' changed nothing"; return 1; fi
  fi
}
fails_case() { # <copy> <what> <file> <slip>
  slip "$@" || return 1
  if tool/ci/download_check.sh "$1" > /dev/null 2>&1; then echo "should fail: $2"; return 1; fi
  rm -rf "$1"
}
passes_case() { # <copy> <what> <file> <slip> [sed on the guide]
  slip "$@" || return 1
  if [ -n "${5:-}" ]; then sed -E "$5" "$guide" > "$1/guida/index.html"; fi
  tool/ci/download_check.sh "$1" > /dev/null || { echo "should pass: $2"; return 1; }
  rm -rf "$1"
}
# Two allowed links on developers.google.com: a page without the ML Kit one is still fine.
passes "only the policy of the two Google links" privacy.html 's|<a href="https://developers.google.com/ml-kit/android-data-disclosure"[^>]*>([^<]*)</a>|\1|'
fails "Google Fonts link" index.html 's|</head>|<link rel="stylesheet" href="https://fonts.googleapis.com/css2?family=Figtree"></head>|'
fails "third-party script" en/privacy.html 's|</body>|<script src="https://example.com/a.js"></script></body>|'
fails "Buy me a coffee widget" en/index.html 's|</body>|<script src="https://buymeacoffee.com/widget.js"></script></body>|'
fails "inline style" privacy.html 's|</head>|<style>body{background:red}</style></head>|'
fails "style attribute" index.html 's|<main id="contenuto">|<main id="contenuto" style="color:red">|'
fails "srcset" index.html 's|<img class="telefono"|<img srcset="https://cdn.example/l.png 2x" class="telefono"|'
fails "single-quoted link" index.html "s|</head>|<link rel='stylesheet' href='https://fonts.gstatic.com/x.css'></head>|"
fails "url() in the stylesheet" sito.css '1s|^|body { background: url(https://tracker.example/p.gif); }|'
fails "bare @import in the stylesheet" sito.css '1s|^|@import "fonts.css";|'
fails "missing font file" fonts/figtree-latin.woff2 rm
fails "missing license" fonts/caprasimo-OFL.txt rm
fails "link to a missing file" index.html 's|src="brand/icon.svg"|src="brand/logo.svg"|'
fails "download through GitHub releases" download.html 's|<ul class="versioni">|&<li><a href="https://github.com/camillobucciarelli/postino/releases/latest" rel="noopener noreferrer">x</a></li>|'
fails "source code link without rel" index.html 's|postino" rel="noopener noreferrer"|postino"|'
fails "absolute link to a missing file" en/index.html 's|<footer class="piede">|<footer class="piede"><a href="https://postino.camillobucciarelli.dev/nope.html">x</a>|'
fails "Buy me a coffee without rel" privacy.html 's|(camillobucciarelli") rel="noopener noreferrer">Offrimi|\1>Offrimi|'
fails "lang" en/index.html 's|<html lang="en"|<html lang="it"|'
fails "menu entry of the other language" en/privacy.html 's|<li><a href="../privacy.html" lang="it"|<li><a href="../index.html" lang="it"|'
fails "menu without the current language" guides/read.html 's| aria-current="true">Italiano|>Italiano|'
fails "hreflang of the other language" index.html 's|hreflang="en" href="[^"]*"|hreflang="en" href="https://postino.camillobucciarelli.dev/index.html"|'
fails "a guide only in one language" en/guides/search.html rm
fails "the menu button gone" support.html 's|popovertarget="lang-menu"||'
fails "site.js that calls a server" site.js '1s|^|fetch("/x");|'
fails "download link" en/download.html 's|\.\./android/latest/Postino.apk|android/latest/Postino.apk|'
fails "privacy link of the product page" en/index.html 's|href="privacy.html"|href="../privacy.html"|'
fails "home link of the privacy page" privacy.html 's|href="index.html"|href="en/index.html"|g'
fails "placeholder on a page published as it is" privacy.html 's|Ultimo aggiornamento|__VERSION__|'
fails "broken markup" privacy.html 's|</ul>|</strong></ul>|'
fails "policy link without rel" en/privacy.html 's|policy" rel="noopener noreferrer">|policy">|'
fails "policy URL on a link element" en/privacy.html 's|</head>|<link href="https://developers.google.com/terms/api-services-user-data-policy" rel="noopener noreferrer"></head>|'
fails "ML Kit link without rel" privacy.html 's|android-data-disclosure" rel="noopener noreferrer"|android-data-disclosure"|'
fails "policy without rel beside ML Kit" privacy.html 's|policy" rel="noopener noreferrer"|policy"|'
fails "other page of the policy host" privacy.html 's|api-services-user-data-policy"|other-page"|'
fails "Cloudflare policy without rel" privacy.html 's|privacypolicy/" rel="noopener noreferrer"|privacypolicy/"|'
fails "other page of Cloudflare" en/privacy.html 's|cloudflare.com/privacypolicy/|cloudflare.com/other/|'
fails "privacy contact other than the guide's" privacy.html 's|mailto:camillo@bucciarelli.dev|mailto:privacy@example.com|'
fails "privacy contact gone" en/privacy.html 's|<a href="mailto:[^"]*">([^<]*)</a>|\1|'
fails "mail link on the product page" index.html 's|<footer class="piede">|<footer class="piede"><a href="mailto:camillo@bucciarelli.dev">x</a>|'
fails "support page gone" support.html rm
fails "twin support page gone" en/support.html rm
fails "support link gone from the product page" index.html 's|href="support.html"|href="privacy.html"|g'
fails "support link gone from the privacy page" en/privacy.html 's|href="support.html"|href="privacy.html"|g'
fails "support contact other than the guide's" support.html 's|mailto:camillo@bucciarelli.dev|mailto:support@example.com|'
fails "placeholder on a support page" en/support.html 's|<main id="contenuto">|&__VERSION__|'
fails "placeholder on the product page" index.html 's|<main id="contenuto">|&<!-- __BUILD__ -->|'
fails "placeholder in the stylesheet" sito.css '1s|^|/* __SHORT_VERSION__ */|'
fails "Open Graph image meta gone" index.html 's|<meta property="og:image" [^>]*>||'
fails "Twitter card meta gone" en/index.html 's|<meta name="twitter:card" [^>]*>||'
fails "missing Open Graph image" og.png rm
fails "empty Open Graph image" og.png d
passes "a link to an id of another page" index.html 's|<li><a href="privacy.html">Privacy|<li><a href="privacy.html#eliminare-i-dati">Privacy|'
fails "a link to a missing id of this page" index.html 's|<a class="salta" href="#contenuto">|<a class="salta" href="#scaricare">|'
fails "a link to a missing id of another page" en/index.html 's|<li><a href="privacy.html">Privacy|<li><a href="privacy.html#nope">Privacy|'
fails "a link to a missing id of the guide" guides/install.html 's|guida/index.html"|guida/index.html#macos"|'
fails "an empty fragment" privacy.html 's|<a class="marchio" href="index.html">|<a class="marchio" href="#">|'
fails "a fragment on a file that is not a page" index.html 's|src="brand/icon.svg"|src="brand/icon.svg#x"|'
fails "the guide linking an id of the privacy page" guide 's|<a href="mailto:([^"]*)">|<a href="../privacy.html#eliminare-i-dati">x</a> <a href="mailto:\1">|'
passes "a page linking an id of its own" en/privacy.html 's|<a class="marchio" href="index.html">|<a class="marchio" href="#eliminare-i-dati">|'
passes "a decorative image" index.html 's|alt="Ricerca su iPhone: da:marta e tre risultati"|alt=""|'
fails "an image without alt" index.html 's| alt="Ricerca su iPhone: da:marta e tre risultati"||'
fails "an image without size" en/index.html 's| width="560" height="1217"||'
fails "a wrapped image without alt" index.html $'s|<img class="telefono" src="img/iphone-ricerca.png" width="560" height="1217" alt="[^"]*">|<img\\\n  class="telefono" src="img/iphone-ricerca.png" width="560" height="1217">|'
passes "another PNG in img" img/altra.png cp:img/iphone-ricerca.png
fails "a JPEG in img" img/foto.jpg cp:img/iphone-ricerca.png
fails "a PNG in icone" icone/icona.png cp:img/iphone-ricerca.png
fails "an icon that loads an image" icone/lock.svg 's|</svg>|<image href="https://tracker.example/p.png"/></svg>|'
fails "an icon with an event handler" icone/check.svg 's|<svg |<svg onload="alert(1)" |'
fails "a missing icon" icone/lock.svg rm
passes "another clean icon" icone/nuova.svg cp:icone/check.svg
fails "an HTML5 tag the check does not know" support.html 's|</main>|<aside>x</aside></main>|'
passes "the HTML5 tags the check knows" support.html 's|</main>|<section><nav><header>x</header></nav></section></main>|'
passes "a link to an id of the guide" guides/install.html 's|guida/index.html"|guida/index.html#macos"|' 's|<h2>macOS</h2>|<h2 id="macos">macOS</h2>|'
# The download pages of the shared release.
fails "beta page gone" beta/download.html rm
fails "beta page without noindex" en/beta/download.html 's|<meta name="robots" content="noindex">||'
fails "a link to the beta page" download.html 's|<ul class="versioni">|&<li><a href="beta/download.html">x</a></li>|'
fails "build number gone" en/beta/download.html 's|__BUILD__||'
fails "build number on the stable page" en/download.html 's|__VERSION__|&__BUILD__|'
fails "a beta file on the public page" download.html 's|macos/latest/Postino.dmg" download>|macos/beta-latest/Postino.dmg" download>x</a> <a href="&|'
fails "wrong extension on the public page" download.html 's|<ul class="versioni">|&<li><a href="windows/__VERSION__/Postino-__VERSION__.tar.gz">x</a></li>|'
fails "Linux gone from the public page" download.html 's|linux/latest/Postino.tar.gz|macos/latest/Postino.dmg|'
fails "wrong extension on the beta page" beta/download.html 's|<ul class="versioni">|&<li><a href="../linux/beta-latest/Postino.zip">x</a></li>|'
fails "beta page linking one folder too high" en/beta/download.html 's|href="../privacy.html"|href="../../../privacy.html"|'
fails "guide without its mail address" guide 's|<a href="mailto:[^"]*">([^<]*)</a>|\1|g; s|mailto:||g'
fails "guide with a third-party font" guide 's|</head>|<link rel="stylesheet" href="https://fonts.googleapis.com/css2?family=Figtree"></head>|'
fails "guide with a missing stylesheet" guide 's|href="../sito.css"|href="../stile.css"|'
settle
echo "download_check.sh ok"
