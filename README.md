# classicOS 1.0 "Spirit"

**Devuan without systemd + Trinity Desktop (classic KDE 3.5) + AppMan.**
A spiritual successor to Mandrake Linux 9.2: a simple, light and predictable
desktop on a modern base, visually consistent from the boot loader to the
desktop, with Merlin the wizard penguin as its mascot.

> [!WARNING]
> **classicOS is in early development and is not stable yet.** Expect bugs, missing
> pieces and breaking changes. Do not install it on a machine with data you cannot
> afford to lose – try it in a virtual machine or from the live USB first.
>
> **The version number is provisional.** "1.0 Spirit" is a working label; the
> version and the release name may still change before the first stable release.

![classicOS desktop with the K Menu](docs/screenshot-desktop-kmenu.png)

## Screenshots

| Boot loader (GRUB) | Boot splash (Plymouth) |
|---|---|
| ![GRUB](docs/screenshot-grub.png) | ![Plymouth](docs/screenshot-plymouth.png) |
| **Login (TDM)** | **Session splash (ksplash)** |
| ![TDM](docs/screenshot-tdm-login.png) | ![ksplash](docs/screenshot-ksplash.png) |
| **Live session (QEMU)** | **Terminal: apt + appman hint** |
| ![Live session](docs/screenshot-live-qemu.png) | ![Konsole](docs/screenshot-konsole-hint.png) |
| **Installer (Calamares)** | |
| ![Calamares](docs/screenshot-calamares.png) | |

*The screenshots come from test runs: a QEMU boot of the ISO (GRUB, Plymouth,
live session) and the built system run under Xvfb (TDM, ksplash, desktop,
Konsole, Calamares – the disk warnings there are only because the test had no
disks). The desktop screenshot shows the earlier K Menu icon; the current one is the round
"classic OS" button visible in the live session.*

## At a glance

| Layer | Component | classicOS look |
|---|---|---|
| Boot loader | GRUB 2 (BIOS + UEFI) | `classicos` theme: wallpaper with Merlin, gold selection |
| Boot | Plymouth | `classicos` theme: Merlin + glass progress bar |
| Init | sysvinit (Devuan), elogind | – |
| Login | TDM | `classicos` theme: user list panel, like Mandrake's KDM |
| Session splash | ksplash | `classicOS` theme with flashing icons |
| Desktop | Trinity R14.1 (KDE 3.5) | **Ia Ora** widget style and window decoration (from the TDE repository, originally by Mandriva), classicOS colour scheme, round "classic OS" K Menu button and K Menu side image |
| Compositing | compton-tde | subtle shadows and menu fading, xrender backend (works on any GPU and in VMs) |
| Software | `apt` (system) + `appman` (AppImages, no root) | hint shown when a terminal opens |
| Installer | Calamares 3.3 | classicOS branding, slideshow in Polish/English |

## Quick start

```bash
# on Devuan / Debian / Ubuntu, as root
apt install debootstrap squashfs-tools xorriso grub-pc-bin grub-efi-amd64-bin \
            grub-common mtools dosfstools curl xz-utils dpkg-dev
sudo ./build.sh              # full build → out/classicOS-1.0-amd64.iso (~1.2 GB)
```

Stages can be run separately: `bootstrap system packages configure pool squashfs iso`
(e.g. after changing artwork: `sudo ./build.sh packages configure squashfs iso`).
You need about 15 GB of free space.

### Building on GitHub (Actions)

The repository contains `.github/workflows/build-iso.yml`:

- **Manual build:** *Actions → Build classicOS ISO → Run workflow*. The ISO and its
  SHA-256 checksum appear as the `classicOS-iso` artifact of the run (kept 14 days).
- **Release:** push a version tag (`git tag v1.0.0 && git push origin v1.0.0`) – the
  ISO is built and attached to a GitHub Release.

A build takes roughly 30–60 minutes on a GitHub-hosted runner.

Testing in QEMU:

```bash
qemu-system-x86_64 -enable-kvm -m 4096 -cdrom out/classicOS-1.0-amd64.iso                                 # BIOS
qemu-system-x86_64 -enable-kvm -m 4096 -bios /usr/share/ovmf/OVMF.fd -cdrom out/classicOS-1.0-amd64.iso  # UEFI
```

Live session: user `live`, password `live`, automatic login, **Install classicOS**
icon on the desktop.

The Devuan `merged` repository redirects Debian packages to random mirrors; when one
is unreachable the build retries automatically (debootstrap with a package cache,
apt with `Acquire::Retries` and repeated attempts).

## Project layout

```
build.sh                      ISO build (debootstrap → chroot → squashfs → grub-mkrescue)
config/build.conf             version, name, mirrors, language, time zone, live user
config/packages/*.list        package lists (checked against Devuan Excalibur and TDE R14.1.x indexes)
scripts/build-packages.sh     builds the classicOS .deb packages (no root needed)
artwork/source/               original artwork (Merlin, logo, wallpapers, K Menu button)
artwork/generate.py           generates all theme assets from artwork/source
packages/                     classicOS package source trees
docs/                         screenshots
```

### classicOS packages

| Package | Contents |
|---|---|
| `classicos-base-files` | `os-release`, `issue`, `lsb-release` (taken over with `dpkg-divert`, so Devuan updates keep working), terminal hint, Trinity APT source, GRUB name and theme |
| `classicos-artwork` | GRUB, Plymouth, TDM and ksplash themes, K Menu side image, icons, logos, wallpapers |
| `classicos-desktop-settings` | TDE defaults in `/etc/trinity/` (Ia Ora, colours, wallpaper, K Menu, ksplash, no KPersonalizer wizard or release-notes pop-ups), TDM theme, compositor, notification sounds through PipeWire, PipeWire autostart without systemd, desktop shortcuts on first login, GTK look |
| `classicos-appman-support` | all AppMan dependencies (core and optional) + the `appman` command |
| `classicos-calamares-settings` | Calamares configuration and branding, offline GRUB installation from `/pool` |
| `classicos-live` | live-session autologin and installer icon (removed after installation) |
| `classicos-desktop` | metapackage tying everything together |

The packages are meant to be published in a classicOS APT repository, so look and
settings changes reach users through a normal `apt upgrade`.

## Terminal: apt and appman

When a terminal opens (and on text-console login) the user sees:

```
  ★ classicOS 1.0 (Spirit)
  │ System packages (kernel, libraries, desktop):  apt
  │     sudo apt update && sudo apt full-upgrade    update the system
  │ Applications (AppImage, no root needed):      appman
  │     appman -q name   search      appman -i name   install
  │     appman -u        update      appman -R name   remove
  └ More: appman -h   Hide this hint: classicos-hint --off
```

The message is in Polish or English depending on `LANG`. It is loaded from
`/etc/bash.bashrc.d/`; Devuan's own `bash.bashrc` is diverted and still sourced.

**AppMan** is a per-user program that updates itself, so the system ships only an
`/usr/bin/appman` launcher. On first use it installs AppMan into `~/.local/bin`
(from the network, or offline from the copy bundled at build time in
`/usr/share/classicos/appman/`) and sets the application directory to
`~/Applications`, so AppMan asks no questions on first start. All dependencies
listed by AppMan (coreutils, curl, grep, sed, wget, 7z, ar, column, file,
notify-send, tar, unzip, xz…) plus FUSE for AppImages (`libfuse2t64`, `fuse3`) and
`zsync` are dependencies of `classicos-appman-support`.

## Hardware and multimedia

- **WiFi and networking:** NetworkManager + `network-manager-tde` tray applet, firmware for Intel/Realtek/Atheros/Broadcom/MediaTek, mobile broadband.
- **Bluetooth:** BlueZ + `tdebluez-trinity`, Bluetooth audio through PipeWire.
- **Sound:** PipeWire + WirePlumber + pipewire-pulse, started in the session by autostart (Devuan has no systemd user units). Classic KDE notification sounds play through `paplay`.
- **Printing and scanning:** CUPS (driverless IPP, ipp-usb), Gutenprint, HPLIP, brlaser, splix, foo2zjs, Epson; SANE + sane-airscan, Kooka.
- **Codecs:** FFmpeg (used by VLC and Firefox for H.264/AAC), xine with the FFmpeg plugin (Amarok), MP3, AAC, HEVC, DVD playback (no CSS), GStreamer good/ugly/libav.
- **Archives:** Ark with 7-Zip (incl. RAR), unrar, unar, zip, ARJ, ACE, CAB, lzip, lz4, lzop, xz, zstd, bzip2.
- **Power and disks:** tdepowersave, UPower, udisks2, NTFS/exFAT/Btrfs, GParted.

## Installer

Calamares copies the system from `filesystem.squashfs` and then:
1. installs the right GRUB from the `/pool` directory on the medium – `grub-pc` (BIOS) or
   `grub-efi-amd64` + `shim-signed` (UEFI, Secure Boot) – without needing internet,
2. removes the live packages (live-boot, live-config, Calamares) together with their Qt6/KF6 dependencies,
3. sets the Plymouth theme and rebuilds the initramfs and GRUB configuration,
4. records the boot disk for future `grub-pc` upgrades.

**Encryption and LVM:** automatic partitioning offers "Encrypt system" (LUKS1, so
GRUB can unlock an encrypted `/boot`; a key file in the initramfs means the
password is typed only once). Manual partitioning allows LUKS on any partition and
creating LVM volume groups. With an encrypted `/boot`, GRUB asks for the password
on its text screen; with an unencrypted `/boot` the password dialog appears in
the Plymouth theme.

## Customisation

- **Name, version, URLs, language, time zone:** `config/build.conf`
  (set `CLASSICOS_HOME_URL`, `CLASSICOS_BUG_URL`, `CLASSICOS_MAINTAINER` – they currently hold placeholders).
- **Artwork:** replace files in `artwork/source/` and run `python3 artwork/generate.py`.
- **Packages:** `config/packages/*.list` (one package per line, `#` starts a comment).
- **Desktop defaults:** `packages/classicos-desktop-settings/etc/trinity/` (TDE's global config directory on Devuan; user settings in `~/.trinity` take precedence).
- **Another style instead of Ia Ora:** change `widgetStyle` in `tdeglobals` and `PluginLib` in `twinrc` (e.g. `plastik` / `twin3_plastik`).

## Status and known limitations

- Tested: a full ISO build, BIOS and UEFI boot in QEMU to the GRUB menu and the
  Plymouth splash, and a BIOS boot all the way to the auto-logged-in live desktop.
  The TDM theme, ksplash, Konsole hint, AppMan launcher and the Calamares welcome
  screen were also checked on the built system. The latest additions (compositor,
  notification sounds, codecs, archivers, wider GRUB menu, hidden TDE first-login
  pop-ups) still need a test on a freshly built ISO.
- The live medium itself boots with Secure Boot disabled (the `grub-mkrescue` image is not signed); the installed system gets Debian's signed `shim` and GRUB.
- Trinity R14.1 is X11 only (no Wayland) – by design.
- No office suite on the medium, to keep the system light – LibreOffice is one command away: `appman -i libreoffice`.
- Ia Ora comes from the official Trinity repository (`tde-style-ia-ora-trinity`, GPL); no Mandriva artwork is included.

## Credits

- Merlin, the classicOS logo and wallpapers: classicOS project artwork.
- Splash-bar icons: Crystal SVG from Trinity (`tdebase-data-trinity`, LGPL).
- AppMan / AM by ivan-hc (GPL-3.0), bundled for offline first use.
