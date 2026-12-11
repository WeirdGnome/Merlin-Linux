#!/bin/bash
# Merlin Linux – budowanie pakietów .deb z katalogu packages/
#
# Użycie: scripts/build-packages.sh [--offline] [katalog_wyjściowy]
#   --offline   nie pobieraj AppMan (starter pobierze go przy pierwszym użyciu)
#
# Nie wymaga roota: dpkg-deb --root-owner-group nadaje właściciela root:root.
set -euo pipefail

PROJECT="$(cd "$(dirname "$0")/.." && pwd)"
# shellcheck source=../config/build.conf
. "$PROJECT/config/build.conf"

OFFLINE=0
if [ "${1:-}" = "--offline" ]; then OFFLINE=1; shift; fi
OUT="${1:-$WORKDIR/debs}"
STAGE="$WORKDIR/debs-src"

log() { printf '\033[1;34m[pakiety]\033[0m %s\n' "$*"; }

rm -rf "$STAGE" "$OUT"
mkdir -p "$STAGE" "$OUT"

# --- Recommends metapakietu: wszystko z list 30–50 -----------------------
RECOMMENDS="$(cat "$PROJECT"/config/packages/{30,40,50}-*.list \
    | sed 's/#.*//; s/[[:space:]]//g' | grep -v '^$' | sort -u | paste -sd, - | sed 's/,/, /g')"

TZ_REGION="${DEFAULT_TIMEZONE%%/*}"
TZ_ZONE="${DEFAULT_TIMEZONE#*/}"
CODENAME_LC="$(echo "$MERLIN_CODENAME" | tr '[:upper:]' '[:lower:]')"

substitute() {
    # Podstawia @ZMIENNE@ we wszystkich plikach tekstowych podanego drzewa
    local tree="$1" f
    while IFS= read -r -d '' f; do
        grep -Iq . "$f" 2>/dev/null || continue      # pomiń pliki binarne
        grep -q '@[A-Z_]*@' "$f" || continue
        sed -i \
            -e "s|@VERSION@|$MERLIN_VERSION|g" \
            -e "s|@CODENAME@|$MERLIN_CODENAME|g" \
            -e "s|@CODENAME_LC@|$CODENAME_LC|g" \
            -e "s|@SUITE@|$DEVUAN_SUITE|g" \
            -e "s|@HOME_URL@|$MERLIN_HOME_URL|g" \
            -e "s|@BUG_URL@|$MERLIN_BUG_URL|g" \
            -e "s|@MAINTAINER@|$MERLIN_MAINTAINER|g" \
            -e "s|@TDE_MIRROR@|$TDE_MIRROR|g" \
            -e "s|@TZ_REGION@|$TZ_REGION|g" \
            -e "s|@TZ_ZONE@|$TZ_ZONE|g" \
            -e "s|@LIVE_USERNAME@|$LIVE_USERNAME|g" \
            -e "s|@LIVE_HOSTNAME@|$LIVE_HOSTNAME|g" \
            -e "s|@RECOMMENDS@|$RECOMMENDS|g" \
            "$f"
    done < <(find "$tree" -type f -print0)
}

for src in "$PROJECT"/packages/*/; do
    name="$(basename "$src")"
    [ -f "$src/DEBIAN/control" ] || continue
    log "przygotowanie $name"
    cp -a "$src" "$STAGE/$name"
    substitute "$STAGE/$name"
done

# --- AppMan dołączony do systemu (kopia offline) ---------------------------
AM_DST="$STAGE/merlin-appman-support/usr/share/merlin/appman/APP-MANAGER"
if [ "$OFFLINE" -eq 0 ]; then
    log "pobieranie AppMan z $APPMAN_URL"
    if curl -fsSL --max-time 60 "$APPMAN_URL" -o "$AM_DST.tmp" && head -n1 "$AM_DST.tmp" | grep -q '^#!'; then
        mv "$AM_DST.tmp" "$AM_DST"
        chmod 0755 "$AM_DST"
        log "AppMan $(grep -m1 '^AMVERSION=' "$AM_DST" | cut -d'"' -f2) dołączony"
    else
        rm -f "$AM_DST.tmp"
        log "UWAGA: nie udało się pobrać AppMan – starter pobierze go przy pierwszym użyciu"
    fi
    # moduły AppMan (pobierane przez niego przy pierwszym użyciu polecenia) –
    # dołączone, żeby np. "appman --launcher plik.AppImage" działało offline
    MOD_DST="$(dirname "$AM_DST")/modules"
    mkdir -p "$MOD_DST"
    for m in database.am install.am management.am template.am; do
        if curl -fsSL --max-time 60 "${APPMAN_URL%/APP-MANAGER}/modules/$m" -o "$MOD_DST/$m.tmp" \
           && [ -s "$MOD_DST/$m.tmp" ]; then
            mv "$MOD_DST/$m.tmp" "$MOD_DST/$m"
        else
            rm -f "$MOD_DST/$m.tmp"
            log "UWAGA: brak modułu AppMan $m"
        fi
    done
    log "moduły AppMan: $(ls "$MOD_DST" | tr '\n' ' ')"
fi

# --- Uprawnienia i budowanie ------------------------------------------------
for dir in "$STAGE"/*/; do
    name="$(basename "$dir")"
    find "$dir" -type d -exec chmod 0755 {} +
    find "$dir" -type f ! -perm -u+x -exec chmod 0644 {} +
    find "$dir" -type f -perm -u+x -exec chmod 0755 {} +
    # pliki konfiguracyjne w /etc oznacz jako conffiles – z wyjątkiem plików
    # przejmowanych przez dpkg-divert (DEBIAN/noconffiles), bo dpkg odłożyłby
    # je jako *.dpkg-dist zamiast zainstalować
    if [ -d "$dir/etc" ]; then
        ( cd "$dir" && find etc -type f | sed 's|^|/|' | sort ) > "$dir/DEBIAN/conffiles"
        if [ -f "$dir/DEBIAN/noconffiles" ]; then
            grep -vxF -f "$dir/DEBIAN/noconffiles" "$dir/DEBIAN/conffiles" > "$dir/DEBIAN/conffiles.new" || true
            mv "$dir/DEBIAN/conffiles.new" "$dir/DEBIAN/conffiles"
        fi
        [ -s "$dir/DEBIAN/conffiles" ] || rm -f "$dir/DEBIAN/conffiles"
    fi
    rm -f "$dir/DEBIAN/noconffiles"
    # md5sums
    ( cd "$dir" && find . -path ./DEBIAN -prune -o -type f -print0 \
        | sed -z 's|^\./||' | sort -z | xargs -0 -r md5sum ) > "$dir/DEBIAN/md5sums"
    # rozmiar instalacji
    size="$(du -sk --exclude=DEBIAN "$dir" | cut -f1)"
    grep -q '^Installed-Size:' "$dir/DEBIAN/control" || \
        sed -i "/^Architecture:/a Installed-Size: $size" "$dir/DEBIAN/control"
    dpkg-deb --root-owner-group -Zxz --build "$dir" "$OUT/" >/dev/null
    log "zbudowano $(basename "$(ls "$OUT"/"$name"_*.deb)")"
done

log "gotowe: $OUT"
