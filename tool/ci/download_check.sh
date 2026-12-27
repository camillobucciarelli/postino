#!/bin/bash
# Checks the website (#173, #254) as tool/ci/site.sh builds it, with the bucket's keys as paths: the pages of
# site/build.py in Italian (root) and English (en/), site.js, sito.css, the local fonts with their OFL licenses, logo and
# favicon (brand/) and the invitees' guide (guida/index.html), which uses the same sito.css.
# Each page: its lang, the same page in the other language (hreflang and language menu), stylesheet, header and footer
# links, no HTML parser errors (xmllint's HTML4 parser, so the HTML5 header/nav/main/section/article/footer are the tags it may
# not know). Every <img> has alt, width and height. A link may end in #fragment: an id of the page it leads to.
# Every page and the guide: every link and url() leads to a file of the site or to a released download, the site's own
# absolute URLs included; nothing is loaded from elsewhere (no script but site.js, no inline style, srcset, @import,
# single-quoted link) and no host is named in an attribute but the site's own and those of the external links below
# (only as those links, with their rel): a download never goes through GitHub's releases. The only mail link is the
# guide's contact, and on the site only in the privacy and support pages. Only the download pages name __VERSION__, and
# the beta ones __BUILD__: officina's site.yml replaces them, and on a push leaves out any file with a placeholder. The
# beta pages are online only from the first beta, so no other page links them. Images in img/ are PNG and icons in
# icone/ SVG, and an icon loads nothing.
# Usage: download_check.sh [built site]   (default: builds build/site)
set -euo pipefail
root=$(cd "$(dirname "$0")/../.." && pwd)
[ $# -gt 0 ] || "$root/tool/ci/site.sh"
dir=${1:-$root/build/site}
guide=$dir/guida/index.html
site=postino.camillobucciarelli.dev
ok=1
fail() { echo "$1"; ok=0; }
# Read once, searched by bash itself: on the release Mac every process started costs about 0.1 s, and there are 34 pages.
read_file=
content=
contains() { # <file> <text>
  if [ "$1" != "$read_file" ]; then
    content=
    [ ! -f "$1" ] || IFS= read -r -d '' content < "$1" || true
    read_file=$1
  fi
  [[ $content == *"$2"* ]]
}
has() { contains "$1" "$2" || fail "$1: missing $2"; }
# The external links the site may have: Buy me a coffee, the source code and its license, Google's policy for the Limited
# Use statement, ML Kit's data disclosure (the QR scanner on Android) and Cloudflare's privacy policy.
external=(https://buymeacoffee.com/camillobucciarelli https://github.com/camillobucciarelli/postino
  https://github.com/camillobucciarelli/postino/blob/main/LICENSE
  https://developers.google.com/terms/api-services-user-data-policy
  https://developers.google.com/ml-kit/android-data-disclosure https://www.cloudflare.com/privacypolicy/)

climb() { # <path>: the ../ from its folder to the root
  local path=$1 up=
  while [ "$path" != "${path#*/}" ]; do path=${path#*/} up=../$up; done
  printf '%s' "$up"
}
page() { # <file> <lang> <the page in Italian> <site root, relative> <the language's root, relative>
  local file=$dir/$1 current p
  has "$file" "<html lang=\"$2\""
  has "$file" "<link rel=\"alternate\" hreflang=\"it\" href=\"https://$site/$3\">"
  has "$file" "<link rel=\"alternate\" hreflang=\"en\" href=\"https://$site/en/$3\">"
  has "$file" '<button type="button" class="lang-button" popovertarget="lang-menu"'
  has "$file" "<li><a href=\"$4$3\" lang=\"it\" hreflang=\"it\""
  has "$file" "<li><a href=\"$4en/$3\" lang=\"en\" hreflang=\"en\""
  current=$(grep -cE '^<li><a href="[^"]*" lang="'"$2"'" hreflang="'"$2"'" aria-current="true">' "$file" || true)
  [ "$current" = 1 ] || fail "$file: the language menu does not mark $2"
  has "$file" "<link rel=\"stylesheet\" href=\"$4sito.css\">"
  has "$file" "<script src=\"$4site.js\"></script>"
  for p in index guides/index download support privacy; do has "$file" "href=\"$5$p.html\""; done
  # Link previews: the Open Graph image of tool/brand_icons.sh.
  has "$file" "<meta property=\"og:image\" content=\"https://$site/og.png\">"
  has "$file" '<meta name="twitter:card" content="summary_large_image">'
  errors=$(xmllint --html --noout "$file" 2>&1 | grep 'parser error' | grep -vE 'Tag (header|nav|main|section|article|footer) invalid' || true)
  [ -z "$errors" ] || fail "$file: $errors"
}
download() { # <file> <bucket root, relative> <alias> <platform:ext>...
  local file=$dir/$1 root=$2 alias=$3 p
  shift 3
  for p in "$@"; do
    has "$file" "href=\"$root${p%%:*}/__VERSION__/Postino-__VERSION__.${p#*:}\""
    has "$file" "href=\"$root${p%%:*}/$alias/Postino.${p#*:}\""
  done
}
links() { # <file> <its path on the bucket> [the mail link allowed there]
  local base path url host frag img attr target
  case $2 in */*) base=${2%/*} ;; *) base=. ;; esac
  # site.js, the site's own, is the only script.
  if grep -vE '<script src="(\.\./)*site\.js"></script>' "$1" | grep -nE "<script|<style|<iframe|<object|<embed|[[:space:]]style=|srcset=|@import|(href|src)='"; then
    fail "$1: loads or links something in a form this check does not read"
  fi
  # Hosts in any attribute (script, inline style and srcset are refused above, so nothing else loads); text may name
  # one, as the Gmail scope does in the privacy policy.
  # Every attribute naming a host is one of the allowed links to it (two on developers.google.com): each such link takes
  # one attribute away, and none may be left.
  local attrs anchors u
  attrs=$(grep -oE '="[^"]*//[A-Za-z0-9.-]+[^"]*"' "$1" | grep -vE "^=\"https://${site//./\\.}[/\"]" || true)
  anchors=$(grep -oE '<a( class="[a-z]+")? href="https://[^"]*" rel="noopener noreferrer"' "$1" || true)
  for u in "${external[@]}"; do
    while [[ $anchors == *"href=\"$u\""* && $attrs == *"=\"$u\""* ]]; do
      anchors=${anchors/"href=\"$u\""/}
      attrs=${attrs/"=\"$u\""/}
    done
  done
  while read -r host; do
    [ -z "$host" ] || fail "$1: names $host other than as an allowed link with rel=\"noopener noreferrer\""
  done <<< "$attrs"
  while read -r img; do
    for attr in 'alt="' 'width="[0-9]+"' 'height="[0-9]+"'; do
      [[ $img =~ \ $attr ]] || fail "$1: $img without ${attr%%=*}"
    done
  done < <(tr '\n' ' ' < "$1" | grep -oE '<img[[:space:]][^>]*>' || true) # one line per tag, even a wrapped one
  while read -r url; do
    # A #fragment names an id of the page the link leads to; alone, of this page.
    frag=
    if [ "$url" != "${url%%#*}" ]; then
      frag=${url#*#}
      url=${url%%#*}
      [ -n "$frag" ] || { fail "$1: empty #fragment"; continue; }
      [ -n "$url" ] || url=${2##*/}
    fi
    case $url in
      https://buymeacoffee.com/camillobucciarelli | https://developers.google.com/terms/api-services-user-data-policy | \
        https://developers.google.com/ml-kit/android-data-disclosure | https://www.cloudflare.com/privacypolicy/ | \
        https://github.com/camillobucciarelli/postino | https://github.com/camillobucciarelli/postino/blob/main/LICENSE) continue ;;
      mailto:*) [ "$url" = "${3:-}" ] || fail "$1: mail link $url"; continue ;;
      "https://$site/"*) path=${url#https://"$site"/} ;;
      *:* | //*) fail "$1: external or unknown link $url"; continue ;;
      *)
        path="$base/$url"
        path=${path#./}
        while [[ $path =~ ^(.*/)?[a-z]+/\.\./(.*)$ ]]; do path=${BASH_REMATCH[1]}${BASH_REMATCH[2]}; done
        ;;
    esac
    # Only the beta pages name the files of the beta channel.
    case $2:$path in
      *beta/download.html:*/beta-latest/Postino.* | *beta/download.html:*/__VERSION__/Postino-__VERSION__.*)
        case ${path%%/*}:${path#*/Postino} in
          macos:*.dmg | android:*.apk | windows:*.zip | linux:*.tar.gz) continue ;;
        esac
        ;;
    esac
    case $path in
      macos/latest/Postino.dmg | android/latest/Postino.apk | windows/latest/Postino.zip | linux/latest/Postino.tar.gz) ;;
      'macos/__VERSION__/Postino-__VERSION__.dmg' | 'android/__VERSION__/Postino-__VERSION__.apk') ;;
      'windows/__VERSION__/Postino-__VERSION__.zip' | 'linux/__VERSION__/Postino-__VERSION__.tar.gz') ;;
      *) [ -f "$dir/$path" ] || { fail "$1: $url is not a file of the site"; continue; } ;;
    esac
    [ -n "$frag" ] || continue
    case $path in
      *.html) target=$dir/$path ;;
      *) fail "$1: #$frag on $url, which is not a page"; continue ;;
    esac
    contains "$target" " id=\"$frag\"" || fail "$1: $url#$frag, but $path has no id=\"$frag\""
  done < <(grep -oE '(href|src)="[^"]*"' "$1" | sed -E 's/^[a-z]+="(.*)"$/\1/')
}

command -v xmllint > /dev/null || { echo "xmllint not found"; exit 1; }
# The privacy contact is the address the guide already publishes, and only that.
contact=$(grep -oE 'mailto:[^"]+' "$guide" | sort -u || true)
[ "$(printf '%s\n' "$contact" | grep -c .)" = 1 ] || fail "$guide: not exactly one mail address: $contact"
# These must exist: the app, the stores and the consoles link them.
for f in index.html download.html support.html privacy.html guides/index.html beta/download.html; do
  for l in '' en/; do [ -f "$dir/$l$f" ] || fail "$l$f is missing"; done
done
while IFS= read -r file; do
  f=${file#"$dir"/}
  [ "$f" != guida/index.html ] || continue
  lang=it
  it=${f#en/}
  [ "$it" = "$f" ] || lang=en
  up=$(climb "$f")
  page "$f" "$lang" "$it" "$up" "$(climb "$it")"
  case $it in
    privacy.html | support.html)
      links "$file" "$f" "$contact"
      has "$file" "<a href=\"$contact\">${contact#mailto:}</a>"
      ;;
    *) links "$file" "$f" ;;
  esac
  # A placeholder, even in a comment, would keep any other page offline until the next release.
  case $it in
    download.html | beta/download.html) has "$file" __VERSION__ ;;
    *) if contains "$file" __ && [[ $content =~ __[A-Z_]+__ ]]; then fail "$file: a placeholder outside the download pages"; fi ;;
  esac
  case $it in
    beta/download.html) has "$file" __BUILD__; has "$file" '<meta name="robots" content="noindex">' ;;
    *)
      if contains "$file" __BUILD__; then fail "$file: only the beta pages name the build"; fi
      if grep -E 'href="[^"]*beta/download\.html"' "$file" | grep -vqE 'hreflang='; then fail "$file: links the beta page, online only from the first beta"; fi
      ;;
  esac
done < <(find "$dir" -name '*.html' | sort)
download download.html '' latest macos:dmg android:apk windows:zip linux:tar.gz
download en/download.html ../ latest macos:dmg android:apk windows:zip linux:tar.gz
download beta/download.html ../ beta-latest macos:dmg android:apk windows:zip linux:tar.gz
download en/beta/download.html ../../ beta-latest macos:dmg android:apk windows:zip linux:tar.gz
for f in privacy.html en/privacy.html; do
  [ -f "$dir/$f" ] || continue
  has "$dir/$f" '<h2 id="eliminare-i-dati">' # stable anchor for the Play Console «Delete data URL»
  has "$dir/$f" 'href="https://developers.google.com/terms/api-services-user-data-policy" rel="noopener noreferrer"'
done
links "$guide" guida/index.html "$contact"
has "$guide" '<link rel="stylesheet" href="../sito.css">'
if grep -nE '(href|src)="[^"#]+#' "$guide"; then fail "$guide: a #fragment of another page, maybe not online yet"; fi
if grep -nE '__[A-Z_]+__' "$dir/sito.css" "$dir/site.js" "$guide"; then fail "a placeholder outside the download pages"; fi
[ -s "$dir/og.png" ] || fail "$dir/og.png: missing or empty (tool/brand_icons.sh)"
[ -s "$dir/site.js" ] || fail "$dir/site.js: missing or empty"
if grep -nE "https?:|fetch|XMLHttp|import|sendBeacon|cookie" "$dir/site.js"; then fail "$dir/site.js: it may only handle the language"; fi
while read -r url; do
  [ -f "$dir/$url" ] || fail "$dir/sito.css: url($url) is not a file of the site"
done < <(grep -oE 'url\([^)]*\)' "$dir/sito.css" | sed -E 's/^url\("?([^")]*)"?\)$/\1/')
if grep -nE '//|@import' "$dir/sito.css"; then fail "$dir/sito.css: loads something from elsewhere"; fi
# An icon is a mask in
# sito.css: plain paths, nothing it could load or run.
for f in "$dir"/img/* "$dir"/icone/*; do
  [ -e "$f" ] || continue
  case ${f#"$dir"/} in
    img/*.png | icone/*.svg) ;;
    *) fail "$f: not a PNG in img/ or an SVG in icone/" ;;
  esac
done
for f in "$dir"/icone/*.svg; do
  [ -e "$f" ] || continue
  if grep -niE '<script|<style|<image|<use|<foreignobject|href|url\(|[[:space:]]on[a-z]+=' "$f"; then
    fail "$f: an icon that loads or runs something"
  fi
done
for font in caprasimo figtree; do
  grep -qF 'SIL Open Font License, Version 1.1' "$dir/fonts/$font-OFL.txt" 2> /dev/null ||
    fail "$dir/fonts/$font-OFL.txt: no OFL"
done

[ "$ok" = 1 ] || exit 1
echo "download ok"
