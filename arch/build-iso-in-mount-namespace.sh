#!/usr/bin/env bash
set -euo pipefail

if [ "$EUID" -ne 0 ] || [ "$#" -ne 2 ]; then
  printf 'Error: this helper must run as root with rootfs and workspace arguments.\n' >&2
  exit 1
fi

rootfs="$1"
workspace="$2"
if [ ! -x "$rootfs/bin/bash" ] || [ ! -d "$workspace" ]; then
  printf 'Error: invalid Arch rootfs or workspace path.\n' >&2
  exit 1
fi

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

cleanup() {
  set +e
  umount "$rootfs/workspace"
  umount "$rootfs/run"
  umount "$rootfs/proc"
  umount -R "$rootfs/sys"
  umount -R "$rootfs/dev"
}
trap cleanup EXIT

chroot "$rootfs" /bin/bash /workspace/arch/build-iso-in-bootstrap.sh

key_fingerprint="$(cat "$rootfs/tmp/lazzite-repo-key")"
if [ -z "$key_fingerprint" ]; then
  printf 'Error: local LAZZITE repository signing key was not created.\n' >&2
  exit 1
fi

chroot "$rootfs" /usr/bin/env \
  LAZZITE_CALAMARES_AUR_DIR=/tmp/calamares-aur/src \
  LAZZITE_REPO_KEY="$key_fingerprint" \
  LAZZITE_WORK_DIR=/tmp/lazzite-work \
  GNUPGHOME=/tmp/lazzite-gnupg \
  /bin/bash /workspace/arch/build-iso.sh
