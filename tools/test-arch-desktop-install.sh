#!/bin/bash
# Install raynux-desktop-kde from freshly built packages into the current
# Arch system and check the debloat rules. For a throwaway container:
#   docker run --rm -v "$PWD:/src" archlinux:latest /src/tools/test-arch-desktop-install.sh
# Expects the raynux-*.pkg.tar.zst files in out/arch-repo/ (or $PKGS).
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
PKGS="${PKGS:-$ROOT/out/arch-repo}"

pacman -Syu --noconfirm >/dev/null
pacman -U --noconfirm "$PKGS"/raynux-common-*.pkg.tar.zst "$PKGS"/raynux-branding-*.pkg.tar.zst \
    "$PKGS"/raynux-desktop-kde-*.pkg.tar.zst > /tmp/pacman.log 2>&1 \
    || { tail -40 /tmp/pacman.log; exit 1; }

fail=0
for p in packagekit packagekit-qt6 discover akonadi kdeconnect plasma-welcome flatpak snapd \
         plasma-meta libreoffice-fresh kpat; do
    if pacman -Q "$p" >/dev/null 2>&1; then echo "FAIL: $p is installed"; fail=1; else echo "ok:   $p not installed"; fi
done
for f in /etc/xdg/baloofilerc /etc/xdg/KDE/UserFeedback.conf /usr/lib/firefox/distribution/policies.json \
         /etc/xdg/kcm-about-distrorc /usr/share/plymouth/themes/raynux/raynux.plymouth \
         /usr/lib/systemd/system/raynux-update.timer /usr/share/raynux/grub/background.jpg \
         /usr/share/sddm/themes/breeze/Main.qml; do
    if [ -e "$f" ]; then echo "ok:   $f"; else echo "FAIL: missing $f"; fail=1; fi
done
for p in wpa_supplicant wireless-regdb; do
    if pacman -Q "$p" >/dev/null 2>&1; then echo "ok:   $p installed (Wi-Fi)"; else echo "FAIL: $p missing (Wi-Fi)"; fail=1; fi
done
if grep -q '^ENABLED=yes' /etc/ufw/ufw.conf; then echo "ok:   ufw enabled at boot"; else echo "FAIL: ufw not enabled"; fail=1; fi
theme="$(plymouth-set-default-theme)"
if [ "$theme" = raynux ]; then echo "ok:   plymouth theme is raynux"; else echo "FAIL: plymouth theme is $theme"; fail=1; fi
echo "Installed packages: $(pacman -Qq | wc -l)"
exit $fail
