# Raynux

Raynux is a debloated Linux distribution in three editions:

| Edition | Base | Desktop | Installer |
|---|---|---|---|
| **Raynux Server** | Debian stable (13 "trixie") | none (headless) | Debian installer + Raynux preseed |
| **Raynux Desktop (Debian)** | Debian stable (13 "trixie") | stripped KDE Plasma 6 | Calamares |
| **Raynux Desktop (Arch)** | Arch Linux (rolling) | stripped KDE Plasma 6 | Calamares |

Raynux is an independent project **based on Debian** and **based on Arch Linux**.
It is not affiliated with or endorsed by either project and uses neither
project's logos.

The two bases are named after their release model, and installed systems
identify that way in `/etc/os-release` (and in the installer):

| Base | os-release `NAME` | `PRETTY_NAME` example | `ID` / `ID_LIKE` |
|---|---|---|---|
| Debian (Server, Desktop) | Raynux Stable | Raynux Stable 13 (based on Debian) | `raynux` / `debian` |
| Arch (Desktop) | Raynux Rolling | Raynux Rolling (based on Arch Linux) | `raynux` / `arch` |

`ID_LIKE` keeps tools that look for the base distribution working.

## What "debloated" means here

- **Only the essentials.** Plasma comes from `plasma-desktop` plus a curated
  list, never from `task-kde-desktop`/`kde-plasma-desktop` (Debian) or the
  `plasma` group/`plasma-meta` (Arch). On Debian, everything is installed with
  `--no-install-recommends`.
- **The desktop set:** plasma-desktop, SDDM, KScreen, PowerDevil, plasma-nm,
  plasma-pa with PipeWire, BlueDevil, System Settings, Dolphin, Konsole,
  KWrite (Kate on Arch, which includes KWrite), Ark, Gwenview, Okular, Firefox
  (ESR on Debian), plasma-firewall with ufw, plus the Plymouth boot splash and
  KInfoCenter (About this System).
- **Not included:** Discover, Akonadi/KMail/Kontact, KDE Connect,
  plasma-welcome, games, office suites. Baloo file indexing is off by
  default.
- **No telemetry:** KUserFeedback is disabled system-wide
  (`/etc/xdg/KDE/UserFeedback.conf`), Firefox telemetry and studies are
  disabled by `policies.json`, popularity-contest is never installed, and the
  installer does no GeoIP lookups and has no log upload.
- **Snap and Flatpak are not preinstalled and not blocked.** There are no apt
  pins, pacman conflicts or `NoExtract` rules for them. Two opt-in
  meta-packages are available:
  - `raynux-flatpak`: Flatpak, the Flathub remote (system-wide) and Discover
    with its Flatpak backend, which also serves as a graphical updater.
  - `raynux-snap`: snapd.

  Both come from the Raynux package repository (see below):
  `sudo apt install raynux-flatpak` or `sudo pacman -S raynux-flatpak`.
- **PackageKit** is masked on Debian if a dependency pulls it in (via a dpkg
  trigger, once). Installing `raynux-flatpak` unmasks it so Discover works.
  It is masked, not pinned.

### Updates without Discover

- **Debian editions:** `unattended-upgrades` runs daily (Debian's default
  policy: security updates).
- **Arch edition:** `raynux-update` with `raynux-update.timer` (daily, on AC
  power only). Set the mode in `/etc/raynux/update.conf`: `install` (the
  default, a full `pacman -Syu`), `download` (download only) or `off`. Run
  `sudo raynux-update` for an interactive upgrade or `raynux-update --check`
  to list pending updates. After a kernel update, reboot soon: Arch removes
  the running kernel's modules.

### Server edition

Minimal Debian base with OpenSSH (root login off; password login on until
you add a key), the ufw firewall (incoming denied except SSH),
unattended-upgrades and conservative kernel/network sysctl hardening
(`/etc/sysctl.d/90-raynux-hardening.conf`). The preseed answers only the
Raynux-specific questions. You are still asked for language, keyboard, time
zone, hostname, user account and partitioning, so the installer never wipes
a disk without confirmation. The live system on the ISO is a rescue shell
with sshd disabled.

## Repository layout

```
assets/                    source artwork: logo, wallpaper(s), brand.md (colors)
packages/                  ONE source tree for all Raynux packages
  Makefile                 `make install-<pkg> DISTRO=debian|arch DESTDIR=...`
  debian/                  Debian packaging (dpkg-buildpackage)
  PKGBUILD                 Arch packaging (split package, same tree)
  <pkg>/files/             installed on both bases
  <pkg>/files-debian/      Debian only
  <pkg>/files-arch/        Arch only
debian/                    live-build configs
  common/                  shared: GRUB boot menu theme, hooks
  desktop/  server/        per-edition config (layered over common/)
  build.sh                 assemble config + lb build
archiso/
  raynux-desktop/          archiso profile (based on releng)
  pkgbuilds/calamares/     Calamares from the upstream tagged release
  aur-packages.txt         pinned AUR packages (snapd)
  build.sh                 mkarchiso wrapper
tools/                     asset generator, build scripts, lint, tests
.github/workflows/         CI: lint, Debian .debs + ISOs, Arch repo + ISO
```

The packages:

| Package | Debian | Arch | Contents |
|---|---|---|---|
| `raynux-common` | yes | yes | Raynux os-release, GRUB background, Raynux repository. Debian: unattended-upgrades on. Arch: `raynux-update` + timer |
| `raynux-server` | yes | no | SSH/ufw/sysctl hardening for the server edition |
| `raynux-branding` | yes | yes | icons, wallpaper, look-and-feel, color scheme, SDDM and Plymouth themes |
| `raynux-desktop-kde` | yes | yes | the curated Plasma desktop (dependencies) + telemetry/Baloo/firewall defaults |
| `raynux-calamares-config` | yes | yes | Calamares settings, modules, `raynux` branding (live media only) |
| `raynux-wallpapers-extra` | yes | yes | optional extra wallpapers: Rays, Tide, Ridges, Mist (light) |
| `raynux-flatpak`, `raynux-snap` | yes | yes | opt-in meta-packages |
| `raynux-keyring` | no | yes | pacman key for the Raynux repository (built once the key exists) |

### Installer (Calamares)

Both desktop editions use the same `settings.conf` sequence: welcome,
location, keyboard, partitioning (with optional LUKS), users, summary. Only
the base-specific steps differ: `initramfscfg`/`initramfs` on Debian,
`initcpiocfg`/`initcpio` on Arch. Base-specific behavior lives in module
configs installed per base (`unpackfs`, `users`, `services-systemd` and two
shellprocess instances):

- `shellprocess@bootloaderprep`: Debian installs the matching GRUB packages
  (BIOS or UEFI, plus LUKS initramfs support) offline from a pool on the
  live image. Arch restores the kernel image and mkinitcpio preset that
  archiso strips, and sets the GRUB background.
- `shellprocess@removelive`: removes live-only packages (Calamares, its
  config, live-boot/live-config or mkinitcpio-archiso/syslinux) and the live
  session setup.

On Debian, Calamares comes from the Debian repositories. On Arch it is built
from the upstream release (`archiso/pkgbuilds/calamares`) into the local
Raynux repository, along with snapd from the AUR (pinned commit).

## Building

Everything builds in containers; the commands below use Docker. ISO builds
need `--privileged`, because live-build and mkarchiso mount filesystems and
use loop devices.

### Debian packages

```bash
docker run --rm -v "$PWD:/src" -w /src debian:trixie bash -c \
  'apt-get update && apt-get install -y --no-install-recommends build-essential debhelper devscripts && tools/build-debs.sh'
```

The packages land in `out/debian/`. To check the desktop install and the
debloat rules in a throwaway container:

```bash
docker run --rm -v "$PWD:/src" debian:trixie /src/tools/test-debian-desktop-install.sh
```

### Debian ISOs (Desktop and Server)

```bash
docker run --rm --privileged -v "$PWD:/src" -w /src debian:trixie bash -c '
  apt-get update && apt-get install -y --no-install-recommends live-build debootstrap xorriso \
    squashfs-tools mtools dosfstools cpio grub-efi-amd64-bin grub-pc-bin ca-certificates
  WORK=/tmp/lb debian/build.sh desktop      # or: server
'
```

The ISO is written to `out/iso/`.

### Arch repository and ISO

```bash
docker run --rm --privileged -v "$PWD:/src" -w /src archlinux:latest bash -c '
  pacman -Syu --noconfirm --needed archiso base-devel git sudo grub
  tools/build-arch-repo.sh          # raynux-*, calamares, snapd -> out/arch-repo/
  WORK=/tmp/archiso archiso/build.sh
'
```

### Lint

```bash
tools/lint.sh
```

This runs shellcheck on every script, yamllint on the workflows, validates
the JSON files and the Calamares configs (against upstream schemas when
`CALAMARES_SRC` points at a Calamares source tree), checks that the
Debian/Arch versions match, and enforces the debloat rules.

### CI

- `lint.yml`: on every push and pull request.
- `build-debian.yml`: builds the .debs (with lintian), runs the desktop
  install test, and builds both Debian ISOs.
- `build-arch.yml`: builds the Arch package repository and ISO, also on the
  1st of every month, since Arch is rolling.

- `publish-repos.yml`: builds, signs and publishes the package
  repositories to GitHub Pages from `main`: when `packages/VERSION` changes,
  on demand, and on the 2nd of every month so snapd stays built against
  current Arch. (Not on tags: the `github-pages` environment only accepts
  deployments from `main`.)

ISOs and packages are also uploaded as workflow artifacts.

## Releases and versions

The release version lives in `packages/VERSION` (currently in sync with
`packages/debian/changelog` and `pkgver` in `packages/PKGBUILD`; `make lint`
checks they match). It shows up in:

- the package versions (`raynux-*` 0.2.0, ...), so installed systems see
  new releases as updates
- the ISO names:
  - `raynux-stable-desktop-<version>-amd64.iso`
  - `raynux-stable-server-<version>-amd64.iso`
  - `raynux-rolling-desktop-<version>-<build date>-x86_64.iso` (the rolling
    edition is rebuilt monthly)
- the installer ("Raynux Stable Desktop 0.2.0") and the boot menu titles
  ("Raynux Stable 0.2.0", "Raynux Rolling 0.2.0")

To release:

```bash
tools/bump-version.sh 0.3.0 "What changed"
git commit -am "Release 0.3.0" && git push
git tag v0.3.0 && git push origin v0.3.0
```

Pushing the version bump to `main` publishes the package repositories; the
tag builds all three ISOs and attaches them plus `SHA256SUMS-debian.txt` / `SHA256SUMS-arch.txt` to a
GitHub Release named "Raynux v0.3.0". Tag builds stop early if the tag does
not match `packages/VERSION`. GitHub limits release files to 2 GiB; the
Arch ISO is just under that (about 2.06 GB), so keep an eye on its size.

Tags can also be created from a phone: on GitHub, **Releases → Draft a new
release → Choose a tag**, type `v0.3.0`, target `main`, and publish. The
build then attaches the ISOs to that release.

## Package repositories

Signed repositories on GitHub Pages carry every `raynux-*` package,
including the opt-ins:

| Base | URL | Configured by |
|---|---|---|
| Debian | `https://raynet-development.github.io/RayNux/apt` (suite `trixie`, component `main`) | `raynux-common`: `/etc/apt/sources.list.d/raynux.sources` + `/usr/share/keyrings/raynux-archive-keyring.asc` |
| Arch | `https://raynet-development.github.io/RayNux/arch/$arch` (`[raynux]`) | the ISO's `/etc/pacman.conf` + `raynux-keyring` |

One-time setup:

1. Run `tools/make-signing-key.sh` on a trusted machine.
2. Commit `packages/keys/raynux-archive-key.asc` (the public key).
3. Add the private key file's contents as the repository secret
   `RAYNUX_SIGNING_KEY`. Keep an offline backup, then delete the file.
   `.gitignore` keeps `*.private.asc` out of git.
4. In the repository settings, set **Pages > Source** to **GitHub Actions**.
5. Run the **Publish package repositories** workflow on `main` (it also
   runs by itself whenever `packages/VERSION` changes on `main`).

Until the public key is committed, everything still builds, but installed
systems get no Raynux repository. Once it is committed, publish the
repositories **before** building the Debian ISOs: the live build installs
`raynux-common`, so its `apt-get update` already reads the Raynux
repository. The signing scripts refuse to sign with a key that does not
match the committed public key.

The repositories can also be built locally:

```bash
RAYNUX_SIGNING_KEY="$(cat raynux-archive-key.private.asc)" tools/make-apt-repo.sh out/debian out/site/apt        # on Debian
RAYNUX_SIGNING_KEY="$(cat raynux-archive-key.private.asc)" tools/make-pacman-repo.sh out/arch-repo out/site/arch # on Arch
```

## Branding: how to swap assets

All artwork is generated from `assets/` by `tools/build-assets.py`, and the
results are committed. Package builds therefore need no image tools.

| Put this... | ...here | It becomes |
|---|---|---|
| Logo (SVG, white on transparent) | `assets/logo/*.svg` | `raynet-logo` icon (SVG + PNG 16-512 px), `raynet-logo-symbolic`, Kickoff icon |
| Wordmark (SVG), optional | `assets/wordmark/*.svg` | replaces the generated "Raynux" wordmark (Inter Display SemiBold outlines, placed right of the logo) |
| Default wallpaper (PNG/JPEG/WebP) | `assets/wallpapers/` (first file) | `/usr/share/wallpapers/Raynux/` (several sizes), lock screen, SDDM, Calamares, boot menus, GRUB |
| Extra wallpapers | `assets/wallpapers-extra/` | `raynux-wallpapers-extra` (one Plasma wallpaper package each, up to 4K) |
| Colors | `assets/brand.md` (`- key: #RRGGBB` lines) | Plasma color scheme accent, SDDM, Calamares sidebar, Plymouth |

Then regenerate and commit:

```bash
docker run --rm -v "$PWD:/src" -w /src debian:trixie bash -c \
  'apt-get update && apt-get install -y --no-install-recommends make python3-pil python3-fonttools fonts-inter \
     fonts-noto-core librsvg2-bin optipng && make assets'
```

The four extra wallpapers are original procedural artwork made by
`tools/make-extra-wallpapers.py` (brand colors plus the logo). To re-render
them, for example after changing `assets/brand.md` or the logo, add
`python3-numpy` to the install line and run `make wallpapers` instead of
`make assets`.

If a source is missing, the generator makes a clearly named `placeholder-*`
asset (a simple ring mark or a gradient) and lists it in
`assets/PLACEHOLDERS.txt`.

Where the logo shows up:

- **Kickoff (application launcher):** set in the Raynux look-and-feel
  layout (`org.raynux.desktop`), which is the default for every new user.
  The layout uses `raynet-logo-symbolic`, so Plasma recolors it for light and
  dark panels. To use the full-color `raynet-logo` instead, change
  `launcherIcon` in
  `packages/branding/files/usr/share/plasma/look-and-feel/org.raynux.desktop/contents/layouts/org.kde.plasma.desktop-layout.js`.
- **About this System:** logo with the wordmark on its right (`raynux-logo-wordmark-symbolic`)
  via `/etc/xdg/kcm-about-distrorc`.
- **Boot:** Plymouth theme `raynux` (black background, logo + wordmark, progress bar, LUKS
  password prompt), the GRUB background, and the live ISO boot menus.
- **SDDM:** the `raynux` theme reuses KDE's Breeze greeter with the Raynux
  wallpaper.

## Status

See the commit history for what has been verified. The .debs, the Arch
packages and all configs are built and checked automatically. All three
ISOs build, and both desktop ISOs boot to a live Plasma session in QEMU.
Installing from the ISOs (Calamares on both bases, the server preseed) still
needs testing in a VM.

On Debian, Calamares installs GRUB into `/EFI/debian`, because Debian's
Secure Boot-signed GRUB has that path built in. The firmware boot entry is
therefore labelled "debian"; the GRUB menu itself shows Raynux.

## License

Raynux's own configuration, scripts and packaging are licensed under the
GNU General Public License v3.0 or later (see `LICENSE`). The RayNet logo
and the Raynux wallpaper are RayNet artwork and are not covered by the GPL.
`raynux.colors` is derived from KDE's Breeze (LGPL-2.0-or-later). The
generated wordmark uses outlines from Inter (SIL Open Font License 1.1).
