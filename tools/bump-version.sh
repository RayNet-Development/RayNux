#!/bin/bash
# Set the Raynux release version everywhere it lives.
#   tools/bump-version.sh 0.3.0 "Short summary of the release"
# Updates packages/VERSION, packages/PKGBUILD (pkgver, pkgrel=1) and adds a
# packages/debian/changelog entry. Then commit, push, and tag:
#   git tag v0.3.0 && git push origin v0.3.0
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
new="${1:?usage: $0 X.Y.Z \"summary\"}"
summary="${2:-Release $new.}"
[[ "$new" =~ ^[0-9]+\.[0-9]+\.[0-9]+$ ]] || { echo "version must look like 1.2.3" >&2; exit 1; }
old="$(cat "$ROOT/packages/VERSION")"
[[ "$new" != "$old" ]] || { echo "already at $new" >&2; exit 1; }

echo "$new" > "$ROOT/packages/VERSION"
sed -i -e "s/^pkgver=.*/pkgver=$new/" -e "s/^pkgrel=.*/pkgrel=1/" "$ROOT/packages/PKGBUILD"
{
    printf 'raynux (%s) unstable; urgency=medium\n\n  * %s\n\n' "$new" "$summary"
    printf ' -- Raynux Maintainers <maintainers@raynux.invalid>  %s\n\n' "$(date -R)"
    cat "$ROOT/packages/debian/changelog"
} > "$ROOT/packages/debian/changelog.new"
mv "$ROOT/packages/debian/changelog.new" "$ROOT/packages/debian/changelog"
echo "Raynux $old -> $new"
