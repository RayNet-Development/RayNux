#!/bin/bash
# Install raynux-desktop-kde the way the live build does (no Recommends)
# into the current Debian system and check the debloat rules.
# Meant for a throwaway debian:trixie container:
#   docker run --rm -v "$PWD:/src" debian:trixie /src/tools/test-debian-desktop-install.sh
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
DEBS="${DEBS:-$ROOT/out/debian}"
export DEBIAN_FRONTEND=noninteractive

apt-get update -qq
apt-get install -y -qq --no-install-recommends \
    "$DEBS"/raynux-common_*.deb "$DEBS"/raynux-branding_*.deb "$DEBS"/raynux-desktop-kde_*.deb > /tmp/apt.log 2>&1 \
    || { grep -B5 -A15 -iE "error|failed" /tmp/apt.log | tail -60; exit 1; }

fail=0
check_absent() {
    for p in "$@"; do
        if dpkg-query -W -f='${db:Status-Abbrev}' "$p" 2>/dev/null | grep -q '^ii'; then
            echo "FAIL: $p is installed"; fail=1
        else
            echo "ok:   $p not installed"
        fi
    done
}
check_absent packagekit plasma-discover akonadi-server kmail kontact kdeconnect plasma-welcome \
    popularity-contest flatpak snapd libreoffice-core kpat task-kde-desktop kde-plasma-desktop

for f in /etc/xdg/baloofilerc /etc/xdg/KDE/UserFeedback.conf /usr/lib/firefox-esr/distribution/policies.json \
         /usr/share/icons/hicolor/scalable/apps/raynet-logo.svg /usr/share/wallpapers/Raynux/metadata.json \
         /usr/share/plasma/look-and-feel/org.raynux.desktop/metadata.json /usr/share/sddm/themes/raynux/theme.conf; do
    if [ -e "$f" ]; then echo "ok:   $f"; else echo "FAIL: missing $f"; fail=1; fi
done

if grep -q '^ENABLED=yes' /etc/ufw/ufw.conf; then
    echo "ok:   ufw enabled at boot"
else
    echo "FAIL: ufw not enabled"; fail=1
fi

for p in wpasupplicant wireless-regdb; do
    if dpkg-query -W -f='${db:Status-Abbrev}' "$p" 2>/dev/null | grep -q '^ii'; then
        echo "ok:   $p installed (Wi-Fi)"
    else
        echo "FAIL: $p missing (Wi-Fi will not work)"; fail=1
    fi
done
if [ "$(plymouth-set-default-theme)" = raynux ]; then
    echo "ok:   plymouth theme is raynux"
else
    echo "FAIL: plymouth theme is $(plymouth-set-default-theme)"; fail=1
fi
for f in /etc/xdg/kcm-about-distrorc /usr/share/icons/hicolor/scalable/apps/raynux-logo-wordmark-symbolic.svg \
         /usr/share/plymouth/themes/raynux/raynux.script /usr/share/raynux/grub/background.jpg \
         /etc/default/grub.d/raynux-background.cfg; do
    if [ -e "$f" ]; then echo "ok:   $f"; else echo "FAIL: missing $f"; fail=1; fi
done

# PackageKit masking: pull it in and check the trigger masks it.
apt-get install -y -qq --no-install-recommends packagekit >/dev/null
if [ "$(readlink /etc/systemd/system/packagekit.service)" = /dev/null ]; then
    echo "ok:   packagekit masked after being pulled in"
else
    echo "FAIL: packagekit not masked"; fail=1
fi

echo "Installed packages: $(dpkg-query -W -f='${db:Status-Abbrev}\n' | grep -c '^ii')"
exit $fail
