#!/bin/bash
# Build a Raynux Debian-based ISO with live-build.
#
#   sudo debian/build.sh desktop   -> out/iso/raynux-stable-desktop-<version>-amd64.iso
#   sudo debian/build.sh server    -> out/iso/raynux-stable-server-<version>-amd64.iso
# <version> comes from packages/VERSION.
#
# Needs: a Debian trixie host or container (privileged: live-build mounts
# proc/sys and uses loop devices), live-build, and the Raynux .debs in
# out/debian/ (tools/build-debs.sh builds them).
set -euo pipefail

EDITION="${1:-}"
case "$EDITION" in
    desktop|server) ;;
    *) echo "usage: $0 desktop|server" >&2; exit 2 ;;
esac

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
VERSION="$(cat "$ROOT/packages/VERSION")"
DEBS="${DEBS:-$ROOT/out/debian}"
OUT="${OUT:-$ROOT/out/iso}"
WORK="${WORK:-$ROOT/out/build/debian-$EDITION}"

[[ $EUID -eq 0 ]] || { echo "live-build must run as root" >&2; exit 1; }
compgen -G "$DEBS/raynux-*.deb" >/dev/null || { echo "no Raynux .debs in $DEBS; run tools/build-debs.sh" >&2; exit 1; }

# Assemble: shared config, then the edition's config on top.
rm -rf "$WORK"
mkdir -p "$WORK"
cp -a "$ROOT/debian/common/." "$WORK/"
cp -a "$ROOT/debian/$EDITION/." "$WORK/"

# Boot menu title with the release version, e.g. "Raynux Stable 0.2.0".
sed -i "s/^title-text: .*/title-text: \"Raynux Stable $VERSION\"/" \
    "$WORK/config/bootloaders/grub-pc/live-theme/theme.txt"

# live-build installs every .deb in packages.chroot, so copy only the
# Raynux packages that belong in this edition. The opt-in packages
# (raynux-flatpak, raynux-snap, raynux-wallpapers-extra) are never put in an
# image.
case "$EDITION" in
    desktop) PKGS=(raynux-common raynux-branding raynux-desktop-kde raynux-calamares-config) ;;
    server)  PKGS=(raynux-common raynux-server) ;;
esac
mkdir -p "$WORK/config/packages.chroot"
for pkg in "${PKGS[@]}"; do
    debs=("$DEBS/${pkg}"_*.deb)
    [[ -e "${debs[0]}" ]] || { echo "missing $pkg in $DEBS" >&2; exit 1; }
    cp "${debs[@]}" "$WORK/config/packages.chroot/"
done

cd "$WORK"
lb clean --purge >/dev/null 2>&1 || true
./auto/config
lb build 2>&1 | tee build.log

mkdir -p "$OUT"
iso=(./*.iso)
mv -v "${iso[0]}" "$OUT/raynux-stable-$EDITION-$VERSION-amd64.iso"
