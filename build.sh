#!/bin/bash
# =============================================================================
#  Merlin Linux – budowanie obrazu ISO (Live + instalator Calamares)
#
#  Devuan (bez systemd) + Trinity Desktop (KDE 3.5) + AppMan,
#  duchowy następca Mandrake Linux 9.2.
#
#  Użycie:  sudo ./build.sh [etap...]
#  Etapy:   bootstrap system packages configure pool squashfs iso   (domyślnie: all)
#           clean  – usuwa katalog roboczy
#  Przykład: sudo ./build.sh                # pełne budowanie
#            sudo ./build.sh packages iso   # przebuduj pakiety Merlin Linux i ISO
#
#  Wymagania hosta (Debian/Devuan/Ubuntu): debootstrap squashfs-tools xorriso
#  grub-pc-bin grub-efi-amd64-bin grub-common mtools dosfstools curl xz-utils
#  dpkg-dev, ok. 15 GB wolnego miejsca.
# =============================================================================
set -euo pipefail

PROJECT="$(cd "$(dirname "$0")" && pwd)"
cd "$PROJECT"
# shellcheck source=config/build.conf
. "$PROJECT/config/build.conf"

CHROOT="$WORKDIR/chroot"
ISODIR="$WORKDIR/iso"
DEBS="$WORKDIR/debs"
CACHE="$WORKDIR/cache"
OUTDIR="$PROJECT/out"

# --- pomocnicze ---------------------------------------------------------------
log()  { printf '\n\033[1;34m==> %s\033[0m\n' "$*"; }
info() { printf '\033[0;36m    %s\033[0m\n' "$*"; }
die()  { printf '\033[1;31mBŁĄD: %s\033[0m\n' "$*" >&2; exit 1; }

in_chroot() {
    chroot "$CHROOT" /usr/bin/env -i \
        HOME=/root TERM="${TERM:-linux}" LANG=C.UTF-8 \
        PATH=/usr/sbin:/usr/bin:/sbin:/bin \
        DEBIAN_FRONTEND=noninteractive DEBCONF_NONINTERACTIVE_SEEN=true \
        MERLIN_NO_INITRAMFS=1 MERLIN_NO_APPSTREAM=1 \
        "$@"
}

apt_in() {
    in_chroot apt-get -y -o Dpkg::Options::=--force-confdef \
        -o Dpkg::Options::=--force-confold -o APT::Install-Recommends=false "$@"
}

apt_retry() {  # apt z ponawianiem – przekierowania na mirrory Debiana bywają zawodne
    local n
    for n in 1 2 3 4 5; do
        apt_in "$@" && return 0
        info "apt: próba $n nieudana – ponawiam"
        sleep 5
    done
    return 1
}

read_list() {  # pakiety z plików list (bez komentarzy)
    cat "$@" | sed 's/#.*//; s/[[:space:]]//g' | grep -v '^$' | sort -u
}

mount_chroot() {
    mountpoint -q "$CHROOT/proc"    || mount -t proc proc "$CHROOT/proc"
    mountpoint -q "$CHROOT/sys"     || mount -t sysfs sys "$CHROOT/sys"
    mountpoint -q "$CHROOT/dev"     || mount --bind /dev "$CHROOT/dev"
    mountpoint -q "$CHROOT/dev/pts" || mount -t devpts devpts "$CHROOT/dev/pts"
    mountpoint -q "$CHROOT/run"     || mount -t tmpfs tmpfs "$CHROOT/run"
    cp -L /etc/resolv.conf "$CHROOT/etc/resolv.conf" 2>/dev/null || true
    # usługi nie mogą startować w chroot (usuwane w etapie squashfs)
    printf '#!/bin/sh\nexit 101\n' > "$CHROOT/usr/sbin/policy-rc.d"
    chmod 755 "$CHROOT/usr/sbin/policy-rc.d"
}

umount_chroot() {
    local m
    for m in run dev/pts dev sys proc; do
        mountpoint -q "$CHROOT/$m" && umount -l "$CHROOT/$m" || true
    done
}
trap umount_chroot EXIT

check_host() {
    [ "$(id -u)" -eq 0 ] || die "uruchom jako root (sudo ./build.sh)"
    local missing="" c
    for c in debootstrap mksquashfs xorriso grub-mkrescue mformat curl xzcat dpkg-deb; do
        command -v "$c" >/dev/null 2>&1 || missing="$missing $c"
    done
    [ -d /usr/lib/grub/i386-pc ]     || missing="$missing grub-pc-bin"
    [ -d /usr/lib/grub/x86_64-efi ]  || missing="$missing grub-efi-amd64-bin"
    [ -z "$missing" ] || die "brak narzędzi na hoście:$missing
  Debian/Devuan/Ubuntu: apt install debootstrap squashfs-tools xorriso grub-pc-bin grub-efi-amd64-bin grub-common mtools dosfstools curl xz-utils dpkg-dev"
}

# Pobiera plik .deb z repozytorium na podstawie indeksu Packages
fetch_deb() {  # fetch_deb <mirror> <suite> <component> <package> <dest>
    local mirror="$1" suite="$2" comp="$3" pkg="$4" dest="$5" file
    curl -fsSL "$mirror/dists/$suite/$comp/binary-$ARCH/Packages.xz" -o "$CACHE/Packages-$comp.xz" || return 1
    file="$(xzcat "$CACHE/Packages-$comp.xz" \
        | awk -v p="$pkg" '/^Package:/{n=$2} /^Filename:/{if(n==p && !done){print $2; done=1}}')"
    [ -n "$file" ] || return 1
    curl -fsSL "$mirror/$file" -o "$dest"
}

# =============================================================================
stage_bootstrap() {
    log "Etap 1/7: debootstrap Devuan $DEVUAN_SUITE ($ARCH)"
    umount_chroot
    rm -rf "$CHROOT"
    mkdir -p "$CHROOT" "$CACHE"

    # Klucz Devuan na hoście (Debian/Ubuntu go nie mają)
    local keyring=/usr/share/keyrings/devuan-archive-keyring.gpg
    if [ ! -s "$keyring" ]; then
        info "pobieranie devuan-keyring"
        fetch_deb "$DEVUAN_MIRROR" "$DEVUAN_SUITE" main devuan-keyring "$CACHE/devuan-keyring.deb" \
            || die "nie udało się pobrać devuan-keyring"
        rm -rf "$CACHE/devuan-keyring"
        dpkg-deb -x "$CACHE/devuan-keyring.deb" "$CACHE/devuan-keyring"
        keyring="$CACHE/devuan-keyring/usr/share/keyrings/devuan-archive-keyring.gpg"
    fi

    # Skrypt debootstrap: natywny dla Devuana albo generyczny "sid"
    local script=/usr/share/debootstrap/scripts/$DEVUAN_SUITE
    [ -e "$script" ] || script=/usr/share/debootstrap/scripts/sid

    # deb.devuan.org/merged przekierowuje pakiety Debiana na losowe mirrory –
    # pojedynczy mirror bywa niedostępny, więc ponawiamy z cache pobranych plików.
    mkdir -p "$CACHE/debootstrap"
    local try
    for try in 1 2 3 4 5 6; do
        rm -rf "$CHROOT"; mkdir -p "$CHROOT"
        if debootstrap --arch="$ARCH" --variant=minbase \
            --cache-dir="$CACHE/debootstrap" \
            --components="$(echo "$DEVUAN_COMPONENTS" | tr ' ' ',')" \
            --include=devuan-keyring,sysvinit-core,eudev,ca-certificates,gnupg,curl,locales,apt-utils,debconf-utils \
            --exclude=systemd,systemd-sysv \
            --keyring="$keyring" \
            "$DEVUAN_SUITE" "$CHROOT" "$DEVUAN_MIRROR" "$script"; then
            return 0
        fi
        info "debootstrap: próba $try nieudana – ponawiam (pobrane pakiety zostają w cache)"
        sleep 3
    done
    die "debootstrap nie powiódł się"
}

# =============================================================================
stage_system() {
    log "Etap 2/7: repozytoria i pakiety systemu"
    mount_chroot

    # Devuan (deb822)
    : > "$CHROOT/etc/apt/sources.list"
    cat > "$CHROOT/etc/apt/sources.list.d/devuan.sources" <<EOF
Types: deb
URIs: $DEVUAN_MIRROR
Suites: $DEVUAN_SUITE $DEVUAN_SUITE-updates $DEVUAN_SUITE-security
Components: $DEVUAN_COMPONENTS
Signed-By: /usr/share/keyrings/devuan-archive-keyring.gpg
EOF
    # Ponawianie pobrań (przekierowania merged -> mirrory Debiana bywają zawodne)
    printf 'Acquire::Retries "10";\nAcquire::http::Timeout "30";\n' > "$CHROOT/etc/apt/apt.conf.d/80merlin-build"

    # APT: domyślnie bez "Recommends" – system ma być lekki
    cat > "$CHROOT/etc/apt/apt.conf.d/60merlin" <<'EOF'
// Merlin Linux: lekki system – pakiety polecane nie są instalowane automatycznie.
// Włącz ponownie: APT::Install-Recommends "true";
APT::Install-Recommends "false";
EOF

    # Trinity: klucz + tymczasowe źródło (docelowe dostarcza merlin-base-files)
    info "klucz repozytorium Trinity"
    curl -fsSL "$TDE_KEYRING_URL" -o "$CHROOT/tmp/trinity-keyring.deb" \
        || die "nie udało się pobrać $TDE_KEYRING_URL"
    in_chroot dpkg -i /tmp/trinity-keyring.deb
    rm -f "$CHROOT/tmp/trinity-keyring.deb"
    echo "deb $TDE_MIRROR $DEVUAN_SUITE main deps" > "$CHROOT/etc/apt/sources.list.d/zz-build-trinity.list"

    # Odpowiedzi debconf (język, klawiatura, firmware)
    cat > "$CHROOT/tmp/preseed.cfg" <<EOF
locales locales/default_environment_locale select $DEFAULT_LOCALE
locales locales/locales_to_be_generated multiselect $DEFAULT_LOCALE UTF-8, $(for l in $EXTRA_LOCALES; do printf '%s UTF-8, ' "$l"; done | sed 's/, $//')
keyboard-configuration keyboard-configuration/layoutcode string $DEFAULT_KEYMAP
keyboard-configuration keyboard-configuration/xkb-keymap select $DEFAULT_KEYMAP
console-setup console-setup/charmap47 select UTF-8
tzdata tzdata/Areas select ${DEFAULT_TIMEZONE%%/*}
tzdata tzdata/Zones/${DEFAULT_TIMEZONE%%/*} select ${DEFAULT_TIMEZONE#*/}
tdm-trinity shared/default-x-display-manager select tdm
EOF
    in_chroot debconf-set-selections /tmp/preseed.cfg

    # Lokalizacje
    : > "$CHROOT/etc/locale.gen"
    for l in $DEFAULT_LOCALE $EXTRA_LOCALES; do echo "$l UTF-8" >> "$CHROOT/etc/locale.gen"; done
    in_chroot locale-gen
    echo "LANG=$DEFAULT_LOCALE" > "$CHROOT/etc/default/locale"
    ln -sf "/usr/share/zoneinfo/$DEFAULT_TIMEZONE" "$CHROOT/etc/localtime"
    echo "$DEFAULT_TIMEZONE" > "$CHROOT/etc/timezone"

    apt_retry update
    apt_retry full-upgrade

    # Pakiety z list (bez list 60/70 – te obsługują pakiety Merlin Linux / etap configure)
    local pkgs
    pkgs="$(read_list config/packages/[1-5]0-*.list)"
    info "instalacja $(echo "$pkgs" | wc -l) pakietów"
    # shellcheck disable=SC2086
    apt_retry install $pkgs

    # Live + instalator
    # shellcheck disable=SC2046
    apt_retry install $(read_list config/packages/70-*.list)

    # Pewność: brak systemd jako init
    if in_chroot dpkg -s systemd-sysv >/dev/null 2>&1; then
        die "do systemu trafił systemd-sysv – sprawdź listy pakietów"
    fi
}

# =============================================================================
stage_packages() {
    log "Etap 3/7: pakiety Merlin Linux"
    "$PROJECT/scripts/build-packages.sh" "$DEBS"
    [ -d "$CHROOT/usr" ] || { info "brak chroot – pomijam instalację"; return 0; }
    mount_chroot
    rm -rf "$CHROOT/tmp/merlin-debs"
    mkdir -p "$CHROOT/tmp/merlin-debs"
    cp "$DEBS"/*.deb "$CHROOT/tmp/merlin-debs/"
    # dodatkowe pakiety (np. Merlin Software Center – scripts/fetch-merlin-software-center.sh)
    if ls "$EXTRA_DEBS"/*.deb >/dev/null 2>&1; then
        info "dodatkowe pakiety: $(cd "$EXTRA_DEBS" && ls -- *.deb | tr '\n' ' ')"
        cp "$EXTRA_DEBS"/*.deb "$CHROOT/tmp/merlin-debs/"
    else
        info "UWAGA: brak pakietów w $EXTRA_DEBS (uruchom scripts/fetch-merlin-software-center.sh i scripts/fetch-merlin-player.sh, scripts/fetch-merlin-firewall.sh, scripts/fetch-merlin-retro.sh, scripts/fetch-merlin-drivers.sh, scripts/fetch-merlin-snapshots.sh)"
    fi
    local debs=() d
    for d in "$CHROOT"/tmp/merlin-debs/*.deb; do debs+=("/tmp/merlin-debs/$(basename "$d")"); done
    apt_in install --reinstall "${debs[@]}"
    rm -rf "$CHROOT/tmp/merlin-debs"
    # od teraz źródło Trinity dostarcza pakiet merlin-base-files
    rm -f "$CHROOT/etc/apt/sources.list.d/zz-build-trinity.list"
    apt_in update
    # oznacz pakiety z list jako zainstalowane ręcznie (autoremove ich nie ruszy)
    # shellcheck disable=SC2046
    in_chroot apt-mark manual $(read_list config/packages/[1-5]0-*.list) >/dev/null
}

# =============================================================================
stage_configure() {
    log "Etap 4/7: konfiguracja systemu"
    mount_chroot

    echo "$LIVE_HOSTNAME" > "$CHROOT/etc/hostname"
    cat > "$CHROOT/etc/hosts" <<EOF
127.0.0.1	localhost
127.0.1.1	$LIVE_HOSTNAME
::1		localhost ip6-localhost ip6-loopback
ff02::1		ip6-allnodes
ff02::2		ip6-allrouters
EOF

    # NetworkManager zarządza wszystkimi interfejsami
    mkdir -p "$CHROOT/etc/NetworkManager/conf.d"
    printf '[ifupdown]\nmanaged=true\n' > "$CHROOT/etc/NetworkManager/conf.d/10-merlin.conf"
    cat > "$CHROOT/etc/network/interfaces" <<'EOF'
# Merlin Linux: sieć konfiguruje NetworkManager
source /etc/network/interfaces.d/*
auto lo
iface lo inet loopback
EOF

    # Plymouth + initramfs (live-boot jest zainstalowany – initrd obsłuży Live)
    in_chroot plymouth-set-default-theme merlin
    in_chroot update-initramfs -u -k all

    # Czcionki motywu GRUB (postinst wygenerował je w chroot)
    ls "$CHROOT"/usr/share/grub/themes/merlin/*.pf2 >/dev/null 2>&1 \
        || info "UWAGA: brak czcionek .pf2 motywu GRUB"

    # Usługi startujące w zainstalowanym systemie (sysvinit)
    local s
    for s in elogind dbus eudev network-manager bluetooth cups cups-browsed avahi-daemon acpid tdm chrony rsyslog cron anacron; do
        [ -x "$CHROOT/etc/init.d/$s" ] && in_chroot update-rc.d "$s" defaults >/dev/null 2>&1 || true
    done
    # Zapora Merlin: usługa przywraca reguły przy starcie, ale zapora jest domyślnie
    # wyłączona (brak /etc/merlin-firewall/config.json = tryb „Wyłączona”).
    # OpenSnitch uruchamia wyłącznie Zapora Merlin (tryb Normalna ochrona).
    [ -x "$CHROOT/etc/init.d/merlin-firewall" ] && in_chroot update-rc.d merlin-firewall defaults >/dev/null 2>&1 || true
    [ -x "$CHROOT/etc/init.d/opensnitch" ] && in_chroot update-rc.d opensnitch disable >/dev/null 2>&1 || true
    rm -f "$CHROOT/etc/merlin-firewall/config.json"
}

# =============================================================================
stage_pool() {
    log "Etap 5/7: pakiety GRUB i sterowniki na nośniku (/pool, /drivers)"
    mount_chroot
    # lista pakietów świeżo zainstalowanego systemu: Menedżer sterowników liczy z niej,
    # czego sterownik potrzebuje na czystym Merlin Linux (pula /drivers, kopia na pendrive)
    mkdir -p "$CHROOT/usr/share/merlin"
    in_chroot dpkg-query -W -f='${Package}\n' | grep -vxE "$(read_list config/packages/70-installer-live.list | paste -sd'|')" \
        > "$CHROOT/usr/share/merlin/base-packages.list" || true
    rm -rf "$ISODIR/pool"
    mkdir -p "$ISODIR/pool/bios" "$ISODIR/pool/efi"
    local set dir
    for set in bios efi; do
        dir="/tmp/pool-$set"
        rm -rf "$CHROOT$dir"; mkdir -p "$CHROOT$dir/partial"
        if [ "$set" = bios ]; then
            apt_retry install --download-only -o Dir::Cache::archives="$dir" grub-pc
        else
            apt_retry install --download-only -o Dir::Cache::archives="$dir" \
                grub-efi-amd64 grub-efi-amd64-signed shim-signed
        fi
        cp "$CHROOT$dir"/*.deb "$ISODIR/pool/$set/"
        rm -rf "${CHROOT:?}$dir"
        info "$set: $(ls "$ISODIR/pool/$set" | wc -l) pakietów"
    done

    # sterowniki zamknięte (NVIDIA 550 / open / 535, Broadcom wl) z nagłówkami jądra z nośnika:
    # instalator i Menedżer sterowników instalują je bez internetu
    rm -rf "$ISODIR/drivers"
    if [ -x "$CHROOT/usr/libexec/merlin-drivers/merlin-drivers-helper" ]; then
        local kver
        kver="$(basename "$(ls -d "$CHROOT"/lib/modules/* | sort -V | tail -n1)")"
        rm -rf "$CHROOT/tmp/drivers-pool"
        in_chroot env MERLIN_DRIVERS_KVER="$kver" /usr/libexec/merlin-drivers/merlin-drivers-helper \
            build-pool /tmp/drivers-pool | grep -E '^(RESULT|LOG (pool|skipped))' || true
        if [ -f "$CHROOT/tmp/drivers-pool/merlin-drivers.json" ]; then
            cp -a "$CHROOT/tmp/drivers-pool" "$ISODIR/drivers"
            info "sterowniki: $(ls "$ISODIR/drivers/packages" | wc -l) pakietów, $(du -sh "$ISODIR/drivers" | cut -f1)"
        else
            info "UWAGA: nie udało się zbudować puli sterowników – ISO bez /drivers"
        fi
        rm -rf "${CHROOT:?}/tmp/drivers-pool"
    else
        info "UWAGA: brak merlin-drivers w systemie – ISO bez puli sterowników"
    fi
}

# =============================================================================
stage_squashfs() {
    log "Etap 6/7: sprzątanie i squashfs"
    mount_chroot
    printf 'Acquire::Retries "10";\n' > "$CHROOT/etc/apt/apt.conf.d/80merlin-build"
    apt_in autoremove --purge
    apt_in clean
    rm -f "$CHROOT/etc/apt/apt.conf.d/80merlin-build"
    rm -f "$CHROOT/usr/sbin/policy-rc.d"
    rm -f "$CHROOT"/etc/ssh/ssh_host_* 2>/dev/null || true
    : > "$CHROOT/etc/machine-id"
    rm -f "$CHROOT/var/lib/dbus/machine-id"
    rm -rf "$CHROOT"/tmp/* "$CHROOT"/var/tmp/* "$CHROOT"/root/.bash_history
    rm -rf "$CHROOT"/var/lib/apt/lists/*_Packages "$CHROOT"/var/lib/apt/lists/*_Sources
    find "$CHROOT/var/log" -type f -exec truncate -s 0 {} +
    : > "$CHROOT/etc/resolv.conf"
    umount_chroot

    mkdir -p "$ISODIR/live"
    local kver
    kver="$(basename "$(ls -1 "$CHROOT"/boot/vmlinuz-* | sort -V | tail -n1)" | sed 's/^vmlinuz-//')"
    info "jądro: $kver"
    cp "$CHROOT/boot/vmlinuz-$kver"    "$ISODIR/live/vmlinuz"
    cp "$CHROOT/boot/initrd.img-$kver" "$ISODIR/live/initrd.img"

    rm -f "$ISODIR/live/filesystem.squashfs"
    mksquashfs "$CHROOT" "$ISODIR/live/filesystem.squashfs" \
        -comp xz -Xbcj x86 -b 1M -noappend -wildcards \
        -e 'proc/*' 'sys/*' 'dev/*' 'run/*' 'tmp/*'
    du -sx --block-size=1 "$CHROOT" | cut -f1 > "$ISODIR/live/filesystem.size"
}

# =============================================================================
stage_iso() {
    log "Etap 7/7: obraz ISO (BIOS + UEFI, hybrydowy – nadaje się na USB)"
    [ -f "$ISODIR/live/filesystem.squashfs" ] || die "brak squashfs – uruchom etap squashfs"
    local G="$ISODIR/boot/grub"
    rm -rf "$G"; mkdir -p "$G/themes"
    cp -r "$CHROOT/usr/share/grub/themes/merlin" "$G/themes/"
    # memtest86+ (jeśli jest)
    mkdir -p "$ISODIR/boot"
    for f in memtest86+x64.bin memtest86+x64.efi; do
        [ -f "$CHROOT/boot/$f" ] && cp "$CHROOT/boot/$f" "$ISODIR/boot/"
    done

    local opts="boot=live components quiet splash"
    local en_tz="Etc/UTC"
    cat > "$G/grub.cfg" <<EOF
# Merlin Linux $MERLIN_VERSION – menu nośnika Live
set default=0
set timeout=10
insmod all_video
insmod gfxterm
insmod png
insmod jpeg
insmod font
loadfont \$prefix/themes/merlin/DejaVuSans-14.pf2
loadfont \$prefix/themes/merlin/DejaVuSans-18.pf2
loadfont \$prefix/themes/merlin/DejaVuSans-Bold-18.pf2
loadfont \$prefix/themes/merlin/DejaVuSansMono-16.pf2
set gfxmode=1920x1080,1600x900,1366x768,1280x1024,1280x800,1024x768,auto
terminal_output gfxterm
set theme=\$prefix/themes/merlin/theme.txt
export theme

menuentry "Merlin Linux $MERLIN_VERSION Live – polski" --class merlin {
    linux /live/vmlinuz $opts locales=pl_PL.UTF-8 keyboard-layouts=pl timezone=Europe/Warsaw
    initrd /live/initrd.img
}
menuentry "Merlin Linux $MERLIN_VERSION Live – English" --class merlin {
    linux /live/vmlinuz $opts locales=en_US.UTF-8 keyboard-layouts=us timezone=$en_tz
    initrd /live/initrd.img
}
menuentry "Merlin Linux Live – bezpieczna grafika (nomodeset)" --class merlin {
    linux /live/vmlinuz $opts locales=$DEFAULT_LOCALE keyboard-layouts=$DEFAULT_KEYMAP nomodeset
    initrd /live/initrd.img
}
menuentry "Merlin Linux Live – wczytaj do pamięci RAM (toram)" --class merlin {
    linux /live/vmlinuz $opts locales=$DEFAULT_LOCALE keyboard-layouts=$DEFAULT_KEYMAP toram
    initrd /live/initrd.img
}
if [ "\$grub_platform" = "efi" ]; then
    if [ -f /boot/memtest86+x64.efi ]; then
        menuentry "Test pamięci (memtest86+)" { chainloader /boot/memtest86+x64.efi }
    fi
    menuentry "Ustawienia firmware UEFI" { fwsetup }
else
    if [ -f /boot/memtest86+x64.bin ]; then
        menuentry "Test pamięci (memtest86+)" { linux16 /boot/memtest86+x64.bin }
    fi
fi
menuentry "Uruchom ponownie" { reboot }
menuentry "Wyłącz komputer" { halt }
EOF

    # README na nośniku
    cat > "$ISODIR/README.txt" <<EOF
Merlin Linux $MERLIN_VERSION "$MERLIN_CODENAME"
Devuan $DEVUAN_SUITE + Trinity Desktop (KDE 3.5) + AppMan

Sesja Live: użytkownik "$LIVE_USERNAME", hasło "live".
Instalacja: ikona "Zainstaluj Merlin Linux" na pulpicie.
Zapis na USB: dd if=$ISO_NAME of=/dev/sdX bs=4M status=progress oflag=sync
EOF
    mkdir -p "$ISODIR/.disk"
    echo "Merlin Linux $MERLIN_VERSION \"$MERLIN_CODENAME\" - $ARCH ($(date -u +%Y%m%d))" > "$ISODIR/.disk/info"

    mkdir -p "$OUTDIR"
    grub-mkrescue -o "$OUTDIR/$ISO_NAME" "$ISODIR" -- \
        -volid "$ISO_LABEL" -joliet on -rockridge on
    ( cd "$OUTDIR" && sha256sum "$ISO_NAME" > "$ISO_NAME.sha256" )
    log "Gotowe: $OUTDIR/$ISO_NAME ($(du -h "$OUTDIR/$ISO_NAME" | cut -f1))"
}

stage_clean() {
    umount_chroot
    rm -rf "$WORKDIR"
    log "usunięto $WORKDIR"
}

# =============================================================================
STAGES=("$@")
[ ${#STAGES[@]} -gt 0 ] || STAGES=(all)
[ "${STAGES[0]}" = all ] && STAGES=(bootstrap system packages configure pool squashfs iso)

check_host
mkdir -p "$WORKDIR"
for s in "${STAGES[@]}"; do
    case "$s" in
        bootstrap|system|packages|configure|pool|squashfs|iso|clean) "stage_$s" ;;
        *) die "nieznany etap: $s" ;;
    esac
done
