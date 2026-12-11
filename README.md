# classicOS 1.0 „Spirit”

**Devuan bez systemd + Trinity Desktop (klasyczne KDE 3.5) + AppMan.**
Duchowy następca Mandrake Linux 9.2 – prosty, lekki, przewidywalny pulpit
na nowoczesnej bazie, spójny wizualnie od GRUB-a po pulpit, z maskotką Merlinem.

| Warstwa | Co jest | Skąd oprawa |
|---|---|---|
| Program rozruchowy | GRUB 2 (BIOS + UEFI) | motyw `classicos` (tapeta „corner”, złote zaznaczenie) |
| Start systemu | Plymouth | motyw `classicos`: Merlin + szklany pasek postępu |
| Init | sysvinit (Devuan), elogind | – |
| Logowanie | TDM | motyw `classicos`: panel z listą użytkowników jak w Mandrake |
| Ekran powitalny | ksplash | motyw `classicOS` z migającymi ikonami |
| Pulpit | Trinity R14.1 (KDE 3.5) | styl i dekoracje **Ia Ora** (z repozytorium TDE, autorstwa Mandrivy), schemat kolorów classicOS, szklany przycisk „classic OS” i menu K z bocznym paskiem |
| Programy | `apt` (system) + `appman` (AppImage bez roota) | podpowiedź po otwarciu terminala |
| Instalator | Calamares 3.3 | branding classicOS, pokaz slajdów PL/EN |

## Szybki start

```bash
# na Devuanie/Debianie/Ubuntu (root)
apt install debootstrap squashfs-tools xorriso grub-pc-bin grub-efi-amd64-bin \
            grub-common mtools dosfstools curl xz-utils dpkg-dev
sudo ./build.sh              # pełne budowanie → out/classicOS-1.0-amd64.iso
```

Etapy można uruchamiać osobno: `bootstrap system packages configure pool squashfs iso`
(np. po zmianie grafiki wystarczy `sudo ./build.sh packages configure squashfs iso`).
Potrzeba ok. 15 GB miejsca; obraz ma ok. 2–2,5 GB.

Test w QEMU:

```bash
qemu-system-x86_64 -enable-kvm -m 4096 -cdrom out/classicOS-1.0-amd64.iso              # BIOS
qemu-system-x86_64 -enable-kvm -m 4096 -bios /usr/share/ovmf/OVMF.fd -cdrom out/...iso  # UEFI
```

Sesja Live: użytkownik `live`, hasło `live`, automatyczne logowanie, ikona
**Zainstaluj classicOS** na pulpicie.

## Struktura projektu

```
build.sh                      budowanie ISO (debootstrap → chroot → squashfs → grub-mkrescue)
config/build.conf             wersja, nazwa, mirrory, język, strefa czasowa, użytkownik Live
config/packages/*.list        listy pakietów (sprawdzone z indeksami Devuan Excalibur i TDE R14.1.x)
scripts/build-packages.sh     buduje pakiety .deb classicOS (bez roota)
artwork/source/               oryginalna grafika (Merlin, logo, tapety)
artwork/generate.py           generuje całą oprawę z artwork/source
packages/                     pakiety classicOS (źródła drzew .deb)
docs/                         zrzuty ekranu z testowego uruchomienia (TDM, ksplash, pulpit, Konsola, Calamares)
```

### Pakiety classicOS

| Pakiet | Zawartość |
|---|---|
| `classicos-base-files` | `os-release`, `issue`, `lsb-release` (przez `dpkg-divert`, więc aktualizacje Devuana działają), podpowiedź terminala, źródło APT Trinity, nazwa i motyw GRUB |
| `classicos-artwork` | motywy GRUB, Plymouth, TDM, ksplash, pasek boczny menu K, ikony, logo, tapety |
| `classicos-desktop-settings` | domyślna konfiguracja TDE w `/etc/trinity/` (styl Ia Ora, kolory, tapeta, menu K, ksplash, bez kreatora KPersonalizer), motyw TDM, autostart PipeWire bez systemd, skróty na pulpicie przy pierwszym logowaniu, wygląd GTK |
| `classicos-appman-support` | wszystkie zależności AppMan (podstawowe i opcjonalne) + polecenie `appman` |
| `classicos-calamares-settings` | konfiguracja i branding Calamares, instalacja GRUB offline z `/pool` |
| `classicos-live` | autologowanie i ikona instalatora w sesji Live (usuwany po instalacji) |
| `classicos-desktop` | metapakiet spinający całość |

Pakiety mają być docelowo publikowane we własnym repozytorium APT – wtedy
zmiany wyglądu i ustawień trafiają do użytkowników zwykłym `apt upgrade`.

## Terminal: apt i appman

Po otwarciu Konsoli (i po zalogowaniu w konsoli tekstowej) użytkownik widzi:

```
  ★ classicOS 1.0 (Spirit)
  │ Pakiety systemowe (jądro, biblioteki, pulpit):  apt
  │     sudo apt update && sudo apt full-upgrade    aktualizacja systemu
  │ Programy (AppImage, bez uprawnień roota):      appman
  │     appman -q nazwa  szukaj      appman -i nazwa  zainstaluj
  │     appman -u        aktualizuj  appman -R nazwa  usuń
  └ Więcej: appman -h   Ukryj tę podpowiedź: classicos-hint --off
```

Komunikat jest po polsku lub angielsku zależnie od `LANG`. Działa przez
`/etc/bash.bashrc.d/` – oryginalny `bash.bashrc` Devuana jest przeniesiony
(`dpkg-divert`) i nadal wczytywany.

**AppMan** jest programem użytkownika, który sam się aktualizuje, więc system
dostarcza tylko starter `/usr/bin/appman`. Przy pierwszym użyciu kopiuje on
AppMan do `~/.local/bin` (z sieci, a bez sieci – z kopii dołączonej przy budowaniu
w `/usr/share/classicos/appman/`) i ustawia katalog programów na `~/Applications`,
więc AppMan nie pyta o nic przy starcie. Zależności z README AppMan
(coreutils, curl, grep, sed, wget, 7z, ar, column, file, notify-send, tar, unzip,
xz…) oraz FUSE dla AppImage (`libfuse2t64`, `fuse3`) i `zsync` są zależnościami
pakietu `classicos-appman-support`.

## Sprzęt

- **WiFi i sieć:** NetworkManager + `network-manager-tde` (aplet TDE), firmware Intel/Realtek/Atheros/Broadcom/MediaTek, modemy.
- **Bluetooth:** BlueZ + `tdebluez-trinity`, dźwięk BT przez PipeWire.
- **Dźwięk:** PipeWire + WirePlumber + pipewire-pulse, uruchamiane w sesji przez autostart (Devuan nie ma jednostek użytkownika systemd).
- **Drukowanie i skanowanie:** CUPS (drukarki bezsterownikowe IPP, ipp-usb), Gutenprint, HPLIP, brlaser, splix, foo2zjs, Epson; SANE + sane-airscan, Kooka.
- **Zasilanie i dyski:** tdepowersave, UPower, udisks2, NTFS/exFAT/Btrfs, GParted.

## Instalator

Calamares kopiuje system z `filesystem.squashfs`, a następnie:
1. instaluje właściwy GRUB z katalogu `/pool` na nośniku – `grub-pc` (BIOS) albo
   `grub-efi-amd64` + `shim-signed` (UEFI, z Secure Boot) – bez potrzeby internetu,
2. usuwa pakiety Live (live-boot, live-config, Calamares) razem z zależnościami Qt6/KF6,
3. ustawia motyw Plymouth, przebudowuje initramfs i GRUB,
4. zapamiętuje dysk rozruchowy dla przyszłych aktualizacji `grub-pc`.

## Dostosowanie

- **Nazwa, wersja, adresy, język, strefa:** `config/build.conf`
  (zmień `CLASSICOS_HOME_URL`, `CLASSICOS_BUG_URL`, `CLASSICOS_MAINTAINER` – teraz są tam wartości zastępcze).
- **Grafika:** podmień pliki w `artwork/source/` i uruchom `python3 artwork/generate.py`.
- **Pakiety:** `config/packages/*.list` (jeden pakiet w wierszu, `#` = komentarz).
- **Wygląd pulpitu:** `packages/classicos-desktop-settings/etc/trinity/` (to globalny katalog konfiguracji TDE w Devuanie; ustawienia użytkownika w `~/.trinity` mają pierwszeństwo).
- **Inny styl zamiast Ia Ora:** zmień `widgetStyle` w `tdeglobals` i `PluginLib` w `twinrc` (np. `plastik` / `twin3_plastik`).

## Znane ograniczenia

- Sam nośnik Live uruchamia się przy wyłączonym Secure Boot (obraz `grub-mkrescue` nie jest podpisany); zainstalowany system dostaje podpisane `shim` i GRUB Debiana.
- Trinity R14.1 to X11 (bez Wayland) – zgodnie z ideą projektu.
- Na nośniku nie ma pakietu biurowego, żeby system był lekki – LibreOffice instaluje się jednym poleceniem `appman -i libreoffice`.
