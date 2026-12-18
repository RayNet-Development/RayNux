#!/bin/bash
# Build a signed pacman repository from .pkg.tar.zst files.
#   tools/make-pacman-repo.sh PKG_DIR OUT_DIR
# Layout: OUT_DIR/x86_64/{raynux.db, raynux.files, *.pkg.tar.zst, *.sig}
# Needs: pacman (repo-add), gnupg. Signing key: see signing-env.sh.
# Symlinks are replaced by copies, since GitHub Pages does not serve them.
set -euo pipefail

PKG_DIR="$(cd "$1" && pwd)"
OUT="$2/x86_64"
# shellcheck source=tools/signing-env.sh
. "$(dirname "$0")/signing-env.sh"

rm -rf "$OUT"
mkdir -p "$OUT"
cp "$PKG_DIR"/*.pkg.tar.zst "$OUT/"
cd "$OUT"
for pkg in *.pkg.tar.zst; do
    gpg --batch --yes --local-user "$KEY_FPR" --detach-sign --no-armor -o "$pkg.sig" "$pkg"
done
repo-add --sign --key "$KEY_FPR" raynux.db.tar.gz ./*.pkg.tar.zst
for link in raynux.db raynux.files raynux.db.sig raynux.files.sig; do
    if [[ -L "$link" ]]; then
        cp --remove-destination "$(readlink -f "$link")" "$link"
    fi
done
echo "pacman repository ready in $OUT"
