# Merlin Linux 1.0 "Spirit"

**Devuan without systemd + Trinity Desktop (classic KDE 3.5) + AppImages, ready to work offline.**
A spiritual successor to Mandrake Linux 9.2: a simple, light and predictable
desktop on a modern base, visually consistent from the boot loader to the
desktop, with Merlin the wizard penguin as its mascot.

> [!WARNING]
> **Merlin Linux is in early development and is not stable yet.** Expect bugs, missing
> pieces and breaking changes. Do not install it on a machine with data you cannot
> afford to lose – try it in a virtual machine or from the live USB first.
>
> **The version number is provisional.** "1.0 Spirit" is a working label; the
> version and the release name may still change before the first stable release.

![Merlin Linux](docs/preview-desktop-wallpaper.jpg)

## Look

| Boot splash (Plymouth) | Boot loader (GRUB) background |
|---|---|
| ![Plymouth](docs/preview-plymouth.jpg) | ![GRUB](docs/preview-grub-background.jpg) |
| **Login (TDM)** | **Session splash (ksplash)** |
| ![TDM](docs/preview-tdm.jpg) | ![ksplash](docs/preview-ksplash.jpg) |

*These are previews of the Merlin Linux theme assets. The system was renamed from its
working name "classicOS"; real screenshots of a running Merlin Linux build will follow
after the next ISO build. Software is installed with
[Merlin Software Center](https://github.com/WeirdGnome/merlin-software-center).*

## At a glance

| Layer | Component | Merlin Linux look |
|---|---|---|
| Boot loader | GRUB 2 (BIOS + UEFI) | `merlin` theme: wallpaper with Merlin, gold selection |
| Boot | Plymouth | `merlin` theme: Merlin + glass progress bar |
| Init | sysvinit (Devuan), elogind | – |
| Login | TDM | `merlin` theme: user list panel, like Mandrake's KDM |
| Session splash | ksplash | `Merlin Linux` theme with flashing icons |
| Desktop | Trinity R14.1 (KDE 3.5) | **Ia Ora** widget style and window decoration (from the TDE repository, originally by Mandriva), Merlin Linux colour scheme, round Merlin K Menu button and K Menu side image |
| Other toolkits | `merlin-toolkit-theme` | GTK 2/3/4, GNOME (libadwaita) and Qt 5/6 programs follow the colours, font, icons and cursor chosen in the Trinity Control Center – see below |
| Compositing | compton-tde | subtle shadows and menu fading, xrender backend (works on any GPU and in VMs) |
| Software | Merlin Software Center: `apt` (system) + AppImages + `appman` | hint shown when a terminal opens |
| Installer | Calamares 3.3 | Merlin Linux branding, slideshow in Polish/English |

## Programs of other toolkits

`merlin-toolkit-theme` (package `merlin-desktop-settings`) runs with every TDE session and
watches the Trinity settings. Whenever the colour scheme, font, icons or cursor change, it:

- recolours Greybird (Greybird-dark for dark schemes) with the TDE colours – CSS, gtkrc,
  SVG and PNG files – into `~/.local/share/themes/Merlin-TDE-a` / `-b` for GTK 2, 3 and 4;
  `xsettingsd` passes the new theme to running GTK programs at once;
- writes the libadwaita colours into `~/.config/gtk-4.0/gtk.css` and light/dark into
  GSettings, because GNOME programs ignore themes;
- writes `~/.config/kdeglobals` (KDE 5 format) for Qt 5/6 and KDE Frameworks programs
  (`QT_QPA_PLATFORMTHEME=kde`);
- makes the TDE icon theme visible to GTK and Qt, with Adwaita as fallback.

GTK 3 programs get the normal TDE title bar instead of drawing their own (client-side
decorations are switched off by `gtk3-nocsd`). GTK 4 and GNOME programs always draw their
own title bar; there is no way to switch that off.

GTK programs change immediately; GNOME and Qt programs on their next start.
`merlin-toolkit-theme apply` runs it once by hand.

## Quick start

```bash
# on Devuan / Debian / Ubuntu, as root
apt install debootstrap squashfs-tools xorriso grub-pc-bin grub-efi-amd64-bin \
            grub-common mtools dosfstools curl xz-utils dpkg-dev
sudo scripts/fetch-merlin-software-center.sh   # Merlin Software Center package
sudo scripts/fetch-merlin-player.sh            # Merlin Player package
sudo scripts/fetch-merlin-firewall.sh          # Merlin Firewall package
sudo scripts/fetch-merlin-retro.sh             # Merlin Retro package
sudo scripts/fetch-merlin-drivers.sh           # Merlin Drivers package (and the /drivers pool)
sudo ./build.sh              # full build → out/MerlinLinux-1.0-amd64.iso (~1.2 GB)
```

Stages can be run separately: `bootstrap system packages configure pool squashfs iso`
(e.g. after changing artwork: `sudo ./build.sh packages configure squashfs iso`).
You need about 15 GB of free space.

### Building on GitHub (Actions)

The repository contains `.github/workflows/build-iso.yml`:

- **Manual build:** *Actions → Build Merlin Linux ISO → Run workflow*. The ISO and its
  SHA-256 checksum appear as the `merlin-linux-iso` artifact of the run (kept 14 days).
- **Release:** push a version tag (`git tag v1.0.0 && git push origin v1.0.0`) – the
  ISO is built and attached to a GitHub Release.

A build takes roughly 30–60 minutes on a GitHub-hosted runner.

Testing in QEMU:

```bash
qemu-system-x86_64 -enable-kvm -m 4096 -cdrom out/MerlinLinux-1.0-amd64.iso                                 # BIOS
qemu-system-x86_64 -enable-kvm -m 4096 -bios /usr/share/ovmf/OVMF.fd -cdrom out/MerlinLinux-1.0-amd64.iso  # UEFI
```

Live session: user `live`, password `live`, automatic login, **Install Merlin Linux**
icon on the desktop.

The Devuan `merged` repository redirects Debian packages to random mirrors; when one
is unreachable the build retries automatically (debootstrap with a package cache,
apt with `Acquire::Retries` and repeated attempts).

## Project layout

```
build.sh                      ISO build (debootstrap → chroot → squashfs → grub-mkrescue)
config/build.conf             version, name, mirrors, language, time zone, live user
config/packages/*.list        package lists (checked against Devuan Excalibur and TDE R14.1.x indexes)
scripts/build-packages.sh     builds the Merlin Linux .deb packages (no root needed)
artwork/source/               original artwork (Merlin, logo, wallpapers, K Menu button)
artwork/generate.py           generates all theme assets from artwork/source
packages/                     Merlin Linux package source trees
docs/                         screenshots
```

### Merlin Linux packages

| Package | Contents |
|---|---|
| `merlin-base-files` | `os-release`, `issue`, `lsb-release` (taken over with `dpkg-divert`, so Devuan updates keep working), terminal hint, Trinity APT source, GRUB name and theme |
| `merlin-artwork` | GRUB, Plymouth, TDM and ksplash themes, K Menu side image, icons, logos, wallpapers |
| `merlin-desktop-settings` | TDE defaults in `/etc/trinity/` (Ia Ora, colours, wallpaper, K Menu, ksplash, no KPersonalizer wizard or release-notes pop-ups), TDM theme, compositor, notification sounds through PipeWire, PipeWire autostart without systemd, desktop shortcuts on first login, GTK look |
| `merlin-appman-support` | all AppMan dependencies (core and optional), the `appman` command and bundled AppMan modules for offline use |
| `merlin-calamares-settings` | Calamares configuration and branding, offline GRUB installation from `/pool` |
| `merlin-live` | live-session autologin and installer icon (removed after installation) |
| `merlin-desktop` | metapackage tying everything together |

The packages are meant to be published in a Merlin Linux APT repository, so look and
settings changes reach users through a normal `apt upgrade`.

## Works offline

Merlin Linux is designed for a computer **without internet access**: boot the DVD or USB
stick, install the system, then install programs from your own AppImage collection.

- **Installation** needs no network: GRUB packages for BIOS and UEFI are on the medium
  (`/pool`), and all drivers, firmware and codecs are included.
- **Programs:** [Merlin Software Center](https://github.com/WeirdGnome/merlin-software-center)
  shows AppImages from `~/AppImages`, any folder you add, and USB sticks / DVDs / disks it
  detects automatically – install, update and remove with one click, or just
  double-click an `.AppImage` file.
- **Films and music:** [Merlin Player](https://github.com/WeirdGnome/merlin-player), a
  classic player (libmpv over OpenGL) with Polish `.txt` subtitles (also downloaded from
  NapiProjekt and OpenSubtitles), bookmarks and
  skipping of damaged files; the screen saver and the lock stay off while a film plays.
- **Firewall:** [Merlin Firewall](https://github.com/WeirdGnome/merlin-firewall) (Zapora
  Merlin), in the spirit of TinyWall – no pop-up questions, just a mode (Normal protection,
  Allow outgoing, Block all, Learning, Off) and a list of programs allowed to use the
  internet (click a window to add it). nftables blocks incoming connections, OpenSnitch
  enforces the per-program list. Installed but **off by default**.
- **Retro effects:** [Merlin Retro](https://github.com/WeirdGnome/merlin-retro) – the whole
  screen as a CRT monitor, an old television, a VHS tape, an old film, a Game Boy or a green or
  amber terminal (scanlines, phosphor mask, glow, colour fringes, tape distortion), drawn by a
  picom shader. Control Center → Appearance, or **Win+Shift+R**. Off by default.
- **Drivers:** [Merlin Drivers](https://github.com/WeirdGnome/merlin-drivers) – a driver manager
  like Linux Mint's: NVIDIA (550, open kernel modules, 535), Broadcom wl, missing firmware,
  microcode; Secure Boot key enrolment. The medium carries every driver choice in `/drivers`
  (about 280 MB), so the installer's **Drivers** page installs the right one **without internet**;
  drivers can also be copied to a USB stick and installed offline later. Kernel headers and DKMS
  are part of every installation, so drivers are rebuilt by themselves after each kernel update.
- **Plastik Evolution theme:** a light blue Plastik look (QtCurve widgets, Plastik window
  decoration with the title in the middle, wave wallpaper, its own sounds), chosen in Control
  Center → Appearance & Themes → Theme Manager. The colors, QtCurve settings and sounds come
  from files made with Gemini; `tools/plastik-evolution/` makes the sounds and the wallpaper.
- **System snapshots:** [Merlin Snapshots](https://github.com/WeirdGnome/merlin-snapshots) –
  the installer puts the system on btrfs (subvolumes `@`, `@home`, `@cache`, `@log`) and makes
  a first snapshot "fresh installation"; one more is made by itself before every installation
  and update. Control Center → System Administration → System Snapshots makes, restores and
  deletes them, and the start menu can start the computer from a snapshot when an update broke
  it. Home folders are never snapshotted. The snapshots use Timeshift's format; Timeshift itself
  is installed (for copies to another disk) but its window is not in the menu.
- **With a network connection** the same window also installs programs from the AppMan
  online catalogue and **system programs from the Devuan repositories** (with descriptions,
  icons and screenshots), opens **`.deb` files** with a dependency check (like gdebi), and a
  tray icon announces updates of everything – AppImages, AppMan programs and the system.
  Its modules are bundled on the medium, so `appman --launcher file.AppImage` also works
  offline.
- **AppStream for Devuan:** Devuan publishes no AppStream metadata, so software centers
  show empty lists. Merlin fetches Debian's metadata for the matching suite after every
  `apt update` (`/usr/libexec/merlin-software-center/merlin-appstream-sync`), which also
  makes `appstreamcli` and other AppStream tools work. Package lists are refreshed once a
  day (`/etc/apt/apt.conf.d/20merlin-periodic`); nothing is installed automatically.

## Terminal: Merlin Software Center, apt and appman

When a terminal opens (and on text-console login) the user sees:

```
  ★ Merlin Linux 1.0 (Spirit)
  │ Programs – AppImages from disk/USB/DVD,
  │   system programs, .deb files, updates:           Merlin Software Center
  │     K Menu → System, or double-click an .AppImage or .deb file
  │ In a terminal: system packages                   apt
  │     sudo apt update && sudo apt full-upgrade     update the system
  │ In a terminal: AppImages from the internet:      appman
  │     appman -q name   search      appman -i name   install
  │     appman -u        update      appman -R name   remove
  └ More: appman -h   Hide this hint: merlin-hint --off
```

The message is in Polish or English depending on `LANG`. It is loaded from
`/etc/bash.bashrc.d/`; Devuan's own `bash.bashrc` is diverted and still sourced.

**AppMan** is a per-user program that updates itself, so the system ships only an
`/usr/bin/appman` launcher. On first use it installs AppMan into `~/.local/bin`
(from the network, or offline from the copy bundled at build time in
`/usr/share/merlin/appman/`), copies the bundled modules and sets the application
directory to `~/AppImages/AppMan` (next to your AppImage collection), so AppMan asks no questions on first start. All
dependencies listed by AppMan plus FUSE for AppImages (`libfuse2t64`, `fuse3`) and
`zsync` are dependencies of `merlin-appman-support`.

**Merlin Software Center** is built from its own repository: `build.sh` installs the
`.deb` found in `work/extra-debs/`, which `scripts/fetch-merlin-software-center.sh`
downloads from the latest release or builds from source.

## Hardware and multimedia

- **WiFi and networking:** NetworkManager + `network-manager-tde` tray applet, firmware for Intel/Realtek/Atheros/Broadcom/MediaTek, mobile broadband.
- **Bluetooth:** BlueZ + `tdebluez-trinity`, Bluetooth audio through PipeWire.
- **Sound:** PipeWire + WirePlumber + pipewire-pulse, started in the session by autostart (Devuan has no systemd user units). Classic KDE notification sounds play through `paplay`.
- **Printing and scanning:** CUPS (driverless IPP, ipp-usb), Gutenprint, HPLIP, brlaser, splix, foo2zjs, Epson; SANE + sane-airscan, Kooka.
- **Codecs:** FFmpeg (used by Merlin Player and Firefox for H.264/AAC), xine with the FFmpeg plugin (Amarok), MP3, AAC, HEVC, DVD playback (no CSS), GStreamer good/ugly/libav.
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
 .
- **Artwork:** replace files in `artwork/source/` and run `python3 artwork/generate.py`.
- **Packages:** `config/packages/*.list` (one package per line, `#` starts a comment).
- **Desktop defaults:** `packages/merlin-desktop-settings/etc/trinity/` (TDE's global config directory on Devuan; user settings in `~/.trinity` take precedence).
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

- Merlin, the Merlin Linux logo and wallpapers: Merlin Linux project artwork (Mateusz Zimniak).
- Splash-bar icons: Crystal SVG from Trinity (`tdebase-data-trinity`, LGPL).
- AppMan / AM by ivan-hc (GPL-3.0), bundled for offline first use.

## License

The build scripts, configuration and the Merlin Linux packages in this repository are
licensed under the **GNU General Public License v3.0 or later** – see [COPYING](COPYING).
© 2026 Mateusz Zimniak. The artwork (Merlin, logos, wallpapers) is not covered by this
license; the bundled third-party components keep their own licenses (see Credits).
