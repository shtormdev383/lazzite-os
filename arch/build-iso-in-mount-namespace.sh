#!/usr/bin/env bash
set -euo pipefail

if [ "$EUID" -ne 0 ] || [ "$#" -ne 3 ]; then
  printf 'Error: this helper must run as root with rootfs, workspace, and cache arguments.\n' >&2
  exit 1
fi
command -v pivot_root >/dev/null

rootfs="$1"
workspace="$2"
package_cache_dir="$3"
if [ ! -x "$rootfs/bin/bash" ] || [ ! -d "$workspace" ] || [ ! -d "$package_cache_dir" ]; then
  printf 'Error: invalid Arch rootfs, workspace, or package cache path.\n' >&2
  exit 1
fi

mount --bind "$rootfs" "$rootfs"
mount --make-private "$rootfs"
mount --rbind /dev "$rootfs/dev"
mount --make-rslave "$rootfs/dev"
mount --rbind /sys "$rootfs/sys"
mount --make-rslave "$rootfs/sys"
mount -t proc proc "$rootfs/proc"
mount -t tmpfs -o mode=0755,nosuid,nodev tmpfs "$rootfs/run"
rm -f "$rootfs/etc/resolv.conf"
cp /etc/resolv.conf "$rootfs/etc/resolv.conf"
mkdir -p "$rootfs/workspace"
mount --bind "$workspace" "$rootfs/workspace"
mount --make-private "$rootfs/workspace"
mkdir -p "$rootfs/var/cache/pacman/pkg"
mount --bind "$package_cache_dir" "$rootfs/var/cache/pacman/pkg"
mount --make-private "$rootfs/var/cache/pacman/pkg"

mkdir -p "$rootfs/old-root"
cd "$rootfs"
pivot_root . old-root
cd /
umount -l /old-root
rmdir /old-root

bash /workspace/arch/build-iso-in-bootstrap.sh

key_fingerprint="$(cat /tmp/lazzite-repo-key)"
if [ -z "$key_fingerprint" ]; then
  printf 'Error: local LAZZITE repository signing key was not created.\n' >&2
  exit 1
fi

env \
  LAZZITE_CALAMARES_AUR_DIR=/tmp/calamares-aur/src \
  LAZZITE_REPO_KEY="$key_fingerprint" \
  LAZZITE_WORK_DIR=/tmp/lazzite-work \
  GNUPGHOME=/tmp/lazzite-gnupg \
  /bin/bash /workspace/arch/build-iso.sh
