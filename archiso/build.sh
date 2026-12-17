#!/bin/bash
# Build the Raynux Desktop (Arch base) ISO with archiso.
#
#   sudo archiso/build.sh     -> out/iso/raynux-desktop-arch-<date>-x86_64.iso
#
# Needs: Arch Linux (or a privileged archlinux container) with archiso, and
# the Raynux package repository in out/arch-repo/ (tools/build-arch-repo.sh).
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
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
# Font for the graphical GRUB menu (UEFI), from the host's grub package.
if [[ -r /usr/share/grub/unicode.pf2 ]]; then
    cp /usr/share/grub/unicode.pf2 "$PROFILE/grub/"
else
    echo "warning: /usr/share/grub/unicode.pf2 not found; UEFI menu falls back to GRUB's built-in font" >&2
fi

mkarchiso -v -r -w "$WORK/work" -o "$OUT" "$PROFILE"
