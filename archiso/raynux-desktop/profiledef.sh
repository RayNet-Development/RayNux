#!/usr/bin/env bash
# shellcheck disable=SC2034
# archiso profile for Raynux Desktop (based on Arch Linux).

iso_name="raynux-rolling-desktop"
iso_label="RAYNUX_$(date --date="@${SOURCE_DATE_EPOCH:-$(date +%s)}" +%Y%m)"
iso_publisher="Raynux"
iso_application="Raynux Desktop live/install medium"
# Release version (packages/VERSION, filled in by archiso/build.sh) plus the
# build date, since the rolling edition is rebuilt monthly.
iso_version="@RAYNUX_VERSION@-$(date --date="@${SOURCE_DATE_EPOCH:-$(date +%s)}" +%Y.%m.%d)"
install_dir="arch"
# GRUB on UEFI (shows the Raynux background); syslinux on BIOS.
bootmodes=('bios.syslinux' 'uefi.grub')
pacman_conf="pacman.conf"
airootfs_image_type="squashfs"
airootfs_image_tool_options=('-comp' 'zstd' '-Xcompression-level' '19' '-b' '1M')
file_permissions=(
  ["/usr/local/bin/raynux-live-setup"]="0:0:755"
)
