#!/bin/bash
# shellcheck disable=SC2015  # "cmd && echo ok || bad" is intended: bad only records a failure
# Static checks for the Raynux tree. Needs: shellcheck, yamllint, python3
# with PyYAML (and jsonschema + CALAMARES_SRC for schema validation).
#   tools/lint.sh
set -uo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
cd "$ROOT" || exit 1
fail=0
step() { printf '\n== %s\n' "$*"; }
bad()  { echo "FAIL: $*"; fail=1; }

step "shellcheck"
mapfile -t scripts < <(git ls-files | while read -r f; do
    [[ -f "$f" ]] || continue
    case "$f" in *.install) echo "$f"; continue ;; esac
    head -c 64 "$f" | grep -qE '^#!.*(ba)?sh' && echo "$f"
done)
shellcheck -x "${scripts[@]}" && echo "ok: ${#scripts[@]} scripts" || bad shellcheck

step "yamllint (workflows)"
if compgen -G ".github/workflows/*.yml" >/dev/null; then
    yamllint -d '{extends: default, rules: {line-length: {max: 160}, truthy: {check-keys: false}, document-start: disable}}' \
        .github/workflows/ && echo "ok" || bad yamllint
fi

step "JSON"
while read -r f; do
    python3 -m json.tool "$f" >/dev/null || bad "invalid JSON: $f"
done < <(git ls-files '*.json')
echo "ok: $(git ls-files '*.json' | wc -l) files"

step "Calamares config"
python3 tools/validate-calamares.py >/dev/null && echo ok || bad "validate-calamares.py"

step "versions"
v="$(cat packages/VERSION)"
deb_v="$(head -1 packages/debian/changelog | sed -E 's/.*\(([^)]+)\).*/\1/')"
arch_v="$(sed -n 's/^pkgver=//p' packages/PKGBUILD)"
[[ "$v" == "$deb_v" && "$v" == "$arch_v" ]] && echo "ok: $v" \
    || bad "VERSION=$v, debian/changelog=$deb_v, PKGBUILD=$arch_v"

step "debloat rules"
# Never: Debian KDE tasks/metas, Arch plasma group/meta, popularity-contest.
forbidden='^\s*(task-kde-desktop|kde-plasma-desktop|kde-standard|kde-full|plasma-meta|plasma|popularity-contest)\s*(,|$)'
for f in packages/debian/control packages/PKGBUILD debian/*/config/package-lists/*.list.chroot archiso/raynux-desktop/packages.x86_64; do
    if grep -nE "$forbidden" "$f"; then bad "forbidden package in $f"; fi
done
# Not preinstalled by default: snap/flatpak/Discover/Akonadi/KDE Connect/welcome.
default_lists=(debian/*/config/package-lists/*.list.chroot archiso/raynux-desktop/packages.x86_64)
desktop_deps="$(sed -n '/^Package: raynux-desktop-kde/,/^Description/p' packages/debian/control)
$(sed -n '/^package_raynux-desktop-kde/,/^}/p' packages/PKGBUILD)"
for p in snapd flatpak plasma-discover discover akonadi-server akonadi kdeconnect plasma-welcome; do
    if grep -qwE "^\s*$p\s*$" "${default_lists[@]}" || grep -qE "(^|[ ,(])$p(,|\s|$)" <<<"$desktop_deps"; then
        bad "$p is preinstalled"
    fi
done
# Snap/Flatpak must not be blocked: no pins, conflicts or NoExtract for them.
if grep -rnE '(Pin:.*(snapd|flatpak)|Package:\s*(snapd|flatpak))' packages debian archiso 2>/dev/null \
   || grep -nE '^(conflicts|Conflicts|Breaks).*(snapd|flatpak)' packages/PKGBUILD packages/debian/control \
   || grep -rnE 'NoExtract.*(snap|flatpak)' archiso packages; then
    bad "snap/flatpak is blocked somewhere"
fi
[[ $fail -eq 0 ]] && echo ok

step "result"
if [[ $fail -eq 0 ]]; then echo "all checks passed"; else echo "some checks FAILED"; fi
exit $fail
