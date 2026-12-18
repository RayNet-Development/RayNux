#!/bin/bash
# Build a signed apt repository from .deb files.
#   tools/make-apt-repo.sh DEB_DIR OUT_DIR
# Layout: OUT_DIR/{pool/main/*.deb, dists/trixie/{InRelease,Release,Release.gpg,main/...}}
# Needs: apt-utils (apt-ftparchive), gnupg. Signing key: see signing-env.sh.
set -euo pipefail

DEB_DIR="$(cd "$1" && pwd)"
OUT="$2"
SUITE=trixie
# shellcheck source=tools/signing-env.sh
. "$(dirname "$0")/signing-env.sh"

rm -rf "$OUT"
mkdir -p "$OUT/pool/main" "$OUT/dists/$SUITE/main/binary-amd64" "$OUT/dists/$SUITE/main/binary-all"
cp "$DEB_DIR"/*.deb "$OUT/pool/main/"

cd "$OUT"
# All Raynux packages are Architecture: all; list them for amd64 too, which
# is the index apt fetches by default.
for arch in amd64 all; do
    apt-ftparchive packages pool/main > "dists/$SUITE/main/binary-$arch/Packages"
    gzip -9kn "dists/$SUITE/main/binary-$arch/Packages"
done
apt-ftparchive \
    -o APT::FTPArchive::Release::Origin=Raynux \
    -o APT::FTPArchive::Release::Label=Raynux \
    -o APT::FTPArchive::Release::Suite="$SUITE" \
    -o APT::FTPArchive::Release::Codename="$SUITE" \
    -o APT::FTPArchive::Release::Architectures="amd64 all" \
    -o APT::FTPArchive::Release::Components=main \
    -o APT::FTPArchive::Release::Description="Raynux packages (based on Debian)" \
    release "dists/$SUITE" > "dists/$SUITE/Release.tmp"
mv "dists/$SUITE/Release.tmp" "dists/$SUITE/Release"
gpg --batch --yes --local-user "$KEY_FPR" --clearsign -o "dists/$SUITE/InRelease" "dists/$SUITE/Release"
gpg --batch --yes --local-user "$KEY_FPR" --armor --detach-sign -o "dists/$SUITE/Release.gpg" "dists/$SUITE/Release"
echo "apt repository ready in $OUT"
