#!/bin/bash
# Merlin Linux – pobiera pakiet .deb programu Merlin z GitHuba do $EXTRA_DEBS.
#   scripts/fetch-merlin-deb.sh <właściciel/repozytorium>
# 1) najnowsze wydanie na GitHubie (plik *_amd64.deb),
# 2) jeśli go nie ma – buduje ze źródeł w czystym Devuanie (wymaga roota).
set -euo pipefail

PROJECT="$(cd "$(dirname "$0")/.." && pwd)"
# shellcheck source=../config/build.conf
. "$PROJECT/config/build.conf"
REPO="${1:?podaj repozytorium, np. $MSC_REPO}"
NAME="${REPO#*/}"
mkdir -p "$EXTRA_DEBS"
log() { printf '\033[1;34m[%s]\033[0m %s\n' "$NAME" "$*"; }

api="https://api.github.com/repos/$REPO/releases/latest"
url="$(curl -fsSL "$api" 2>/dev/null | grep -o '"browser_download_url": *"[^"]*_amd64\.deb"' \
        | head -n1 | sed 's/.*"\(https[^"]*\)"/\1/' || true)"
if [ -n "$url" ]; then
    log "pobieranie wydania: $url"
    curl -fsSL "$url" -o "$EXTRA_DEBS/$(basename "$url")"
    exit 0
fi

log "brak wydania – budowanie ze źródeł ($REPO)"
[ "$(id -u)" -eq 0 ] || { echo "budowanie ze źródeł wymaga roota" >&2; exit 1; }
src="$WORKDIR/$NAME-src"
rm -rf "${src:?}"
git clone --depth 1 "https://github.com/$REPO.git" "$src"
CHROOT="$WORKDIR/$NAME-chroot" "$src/packaging/build-in-devuan.sh" "$EXTRA_DEBS"
