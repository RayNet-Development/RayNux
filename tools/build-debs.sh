#!/bin/bash
# Build the Raynux .deb packages from packages/ into out/debian/.
# Run on Debian (or in a debian:trixie container) with debhelper installed.
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
OUT="${1:-$ROOT/out/debian}"
WORK="$(mktemp -d)"
trap 'rm -rf "$WORK"' EXIT

cp -a "$ROOT/packages" "$WORK/raynux"
(cd "$WORK/raynux" && dpkg-buildpackage -us -uc -b)
mkdir -p "$OUT"
cp "$WORK"/*.deb "$OUT"/
echo "Built packages in $OUT:"
ls -1 "$OUT"
