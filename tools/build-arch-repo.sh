#!/bin/bash
# Build the Raynux Arch package repository into out/arch-repo/:
#   - the raynux-* split packages (packages/PKGBUILD)
#   - calamares (archiso/pkgbuilds/calamares)
#   - pinned AUR packages (archiso/aur-packages.txt)
# Run on Arch (or an archlinux container) as root; builds run as an
# unprivileged "builder" user, as makepkg requires.
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
REPO="${REPO:-$ROOT/out/arch-repo}"
WORK="$(mktemp -d)"
trap 'rm -rf "$WORK"' EXIT

[[ $EUID -eq 0 ]] || { echo "run as root (needs pacman for build dependencies)" >&2; exit 1; }
id builder >/dev/null 2>&1 || useradd -m builder
install -m 0440 /dev/stdin /etc/sudoers.d/builder <<<"builder ALL=(ALL) NOPASSWD: /usr/bin/pacman"
pacman -S --needed --noconfirm base-devel git sudo >/dev/null

mkdir -p "$REPO"
chown builder "$WORK"

build_dir() {
    # $1: directory containing a PKGBUILD; extra args go to makepkg.
    local dir="$1"; shift
    chown -R builder "$dir"
    (cd "$dir" && sudo -u builder makepkg -f --noconfirm "$@")
    cp "$dir"/*.pkg.tar.zst "$REPO"/
}

# Raynux configuration packages. Runtime deps (calamares, snapd) are built
# here, so skip makepkg's dependency check for this split package.
cp -a "$ROOT/packages" "$WORK/raynux"
build_dir "$WORK/raynux" --nodeps

# Calamares from the upstream release.
cp -a "$ROOT/archiso/pkgbuilds/calamares" "$WORK/calamares"
build_dir "$WORK/calamares" --syncdeps

# Pinned AUR packages.
while read -r name commit; do
    [[ -z "$name" || "$name" == \#* ]] && continue
    sudo -u builder git clone -q "https://aur.archlinux.org/$name.git" "$WORK/aur-$name"
    sudo -u builder git -C "$WORK/aur-$name" checkout -q "$commit"
    build_dir "$WORK/aur-$name" --syncdeps
done < "$ROOT/archiso/aur-packages.txt"

repo-add -q -R "$REPO/raynux.db.tar.gz" "$REPO"/*.pkg.tar.zst
echo "Raynux Arch repository in $REPO:"
ls -1 "$REPO"
