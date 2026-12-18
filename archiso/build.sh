#!/bin/bash
# Build the Raynux Desktop (Arch base) ISO with archiso.
#
#   sudo archiso/build.sh     -> out/iso/raynux-rolling-desktop-<version>-<date>-x86_64.iso
# <version> comes from packages/VERSION.
#
# Needs: Arch Linux (or a privileged archlinux container) with archiso, and
# the Raynux package repository in out/arch-repo/ (tools/build-arch-repo.sh).
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
VERSION="$(cat "$ROOT/packages/VERSION")"
REPO="${REPO:-$ROOT/out/arch-repo}"
OUT="${OUT:-$ROOT/out/iso}"
WORK="${WORK:-$ROOT/out/build/archiso}"

[[ $EUID -eq 0 ]] || { echo "mkarchiso must run as root" >&2; exit 1; }
[[ -f "$REPO/raynux.db.tar.gz" ]] || { echo "no Raynux repo in $REPO; run tools/build-arch-repo.sh" >&2; exit 1; }

PROFILE="$WORK/profile"
rm -rf "$WORK"
mkdir -p "$PROFILE" "$OUT"
cp -a "$ROOT/archiso/raynux-desktop/." "$PROFILE/"
sed -i "s|@RAYNUX_REPO@|$REPO|" "$PROFILE/pacman.conf"
# Release version in the ISO name and boot menu titles.
sed -i "s/@RAYNUX_VERSION@/$VERSION/" "$PROFILE/profiledef.sh"
sed -i "s/^title-text: .*/title-text: \"Raynux Rolling $VERSION\"/" "$PROFILE/grub/theme/theme.txt"
sed -i "s/^MENU TITLE .*/MENU TITLE Raynux Rolling $VERSION/" "$PROFILE/syslinux/archiso_head.cfg"
# Hosted Raynux repository: when the signing key exists, the ISO (and the
# system installed from it) gets raynux-keyring and a [raynux] repository.
if [[ -f "$ROOT/packages/keys/raynux-archive-key.asc" ]]; then
    printf '\n# Raynux repository signing key\nraynux-keyring\n' >> "$PROFILE/packages.x86_64"
    cat >> "$PROFILE/airootfs/etc/pacman.conf" <<'CONF'

# Raynux packages (raynux-* and opt-ins such as raynux-flatpak, raynux-snap).
[raynux]
Server = https://raynet-development.github.io/RayNux/arch/$arch
CONF
    echo "Raynux pacman repository enabled"
else
    echo "warning: packages/keys/raynux-archive-key.asc missing; ISO built without the Raynux repository" >&2
fi

# Font for the graphical GRUB menu (UEFI), from the host's grub package.
if [[ -r /usr/share/grub/unicode.pf2 ]]; then
    cp /usr/share/grub/unicode.pf2 "$PROFILE/grub/"
else
    echo "warning: /usr/share/grub/unicode.pf2 not found; UEFI menu falls back to GRUB's built-in font" >&2
fi

mkarchiso -v -r -w "$WORK/work" -o "$OUT" "$PROFILE"
