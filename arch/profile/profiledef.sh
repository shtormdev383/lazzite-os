#!/usr/bin/env bash

iso_name="LAZZITE-ARCH-BETA"
iso_label="LAZZITE_ARCH"
iso_publisher="LAZZITE OS Project"
iso_application="LAZZITE OS Arch Edition Beta 0.1"
iso_version="0.1"
install_dir="lazzite"
buildmodes=('iso')
bootmodes=('bios.syslinux' 'uefi.grub')
arch="x86_64"
pacman_conf="pacman.conf"
airootfs_image_type="squashfs"
airootfs_image_tool_options=('-comp' 'zstd' '-Xcompression-level' '19' '-b' '1M')
file_permissions=(
  ["/root"]="0:0:750"
  ["/home/liveuser/"]="1000:1000:750"
  ["/etc/calamares"]="0:0:755"
  ["/etc/calamares/modules"]="0:0:755"
  ["/etc/calamares/settings.conf"]="0:0:644"
  ["/etc/calamares/modules/bootloader.conf"]="0:0:644"
  ["/etc/calamares/modules/displaymanager.conf"]="0:0:644"
  ["/etc/calamares/modules/packages.conf"]="0:0:644"
  ["/etc/calamares/modules/partition.conf"]="0:0:644"
  ["/etc/calamares/modules/shellprocess-lazzite-cleanup.conf"]="0:0:644"
  ["/etc/calamares/modules/unpackfs.conf"]="0:0:644"
  ["/etc/calamares/modules/users.conf"]="0:0:644"
  ["/etc/sudoers.d/10-lazzite-live"]="0:0:440"
  ["/etc/systemd/system-generators/lazzite-live-services"]="0:0:755"
  ["/usr/local/libexec/lazzite-live-user"]="0:0:755"
  ["/usr/local/bin/lazzite-live-welcome"]="0:0:755"
  ["/usr/local/bin/calamares-install-lazzite"]="0:0:755"
)
