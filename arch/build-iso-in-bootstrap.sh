#!/usr/bin/env bash
set -euo pipefail

if [ "$EUID" -ne 0 ]; then
  printf 'Error: Arch bootstrap preparation must run as root.\n' >&2
  exit 1
fi

WORKSPACE=/workspace
printf 'Server = https://archive.archlinux.org/repos/2026/10/02/$repo/os/$arch\n' \
  >/etc/pacman.d/mirrorlist
pacman-key --init
pacman-key --populate archlinux
pacman -Syyuu --needed --noconfirm \
  archiso grub syslinux git base-devel sudo file dosfstools mtools \
  xorriso squashfs-tools

grep -F -q 'NAME="Arch Linux"' /etc/os-release
[ "$(uname -m)" = x86_64 ]
bash "$WORKSPACE/arch/validate-profile.sh"
for tool in mkarchiso pacman makepkg repo-add sha256sum xorriso mksquashfs; do
  command -v "$tool" >/dev/null || {
    printf 'Error: required Arch build tool is missing: %s\n' "$tool" >&2
    exit 1
  }
done
pacman -Si plasma-x11-session xorg-server xorg-xinit >/dev/null
pacman -Si shadow >/dev/null

generator_test_dir="$(mktemp -d /tmp/lazzite-live-generator.XXXXXX)"
sh "$WORKSPACE/arch/profile/airootfs/etc/systemd/system-generators/lazzite-live-services" \
  "$generator_test_dir"
if [ "$(readlink "$generator_test_dir/multi-user.target.wants/lazzite-live-user.service")" \
  != /usr/lib/systemd/system/lazzite-live-user.service ]; then
  printf 'Error: the live-user systemd generator did not create its target link.\n' >&2
  exit 1
fi
rm -f \
  "$generator_test_dir/multi-user.target.wants/lazzite-live-user.service" \
  "$generator_test_dir/multi-user.target.wants/NetworkManager.service" \
  "$generator_test_dir/multi-user.target.wants/bluetooth.service" \
  "$generator_test_dir/multi-user.target.wants/systemd-timesyncd.service" \
  "$generator_test_dir/graphical.target.wants/sddm.service"
rmdir \
  "$generator_test_dir/multi-user.target.wants" \
  "$generator_test_dir/graphical.target.wants" \
  "$generator_test_dir"

useradd -m -G wheel lazzite-builder
printf 'lazzite-builder ALL=(root) NOPASSWD: /usr/bin/pacman\n' \
  >/etc/sudoers.d/lazzite-builder
chmod 0440 /etc/sudoers.d/lazzite-builder

mkdir -m 0700 /tmp/lazzite-gnupg /tmp/lazzite-repo
mkdir -p "$WORKSPACE/arch/profile/airootfs/usr/share/pacman/keyrings"
gpg --homedir /tmp/lazzite-gnupg --batch --passphrase '' \
  --quick-generate-key "LAZZITE Build Repository <build@lazzite.invalid>" ed25519 sign 0
key_fingerprint="$(gpg --homedir /tmp/lazzite-gnupg --with-colons \
  --list-secret-keys "LAZZITE Build Repository" | awk -F: '$1 == "fpr" { print $10; exit }')"
if [ -z "$key_fingerprint" ]; then
  printf 'Error: failed to create the LAZZITE package signing key.\n' >&2
  exit 1
fi
gpg --homedir /tmp/lazzite-gnupg --export "$key_fingerprint" \
  >"$WORKSPACE/arch/profile/airootfs/usr/share/pacman/keyrings/lazzite.gpg"
printf '%s:4:\n' "$key_fingerprint" \
  >"$WORKSPACE/arch/profile/airootfs/usr/share/pacman/keyrings/lazzite-trusted"
pacman-key --add "$WORKSPACE/arch/profile/airootfs/usr/share/pacman/keyrings/lazzite.gpg"
pacman-key --lsign-key "$key_fingerprint"
printf '%s\n' "$key_fingerprint" >/tmp/lazzite-repo-key

mkdir -p /tmp/calamares-aur
git clone --no-checkout https://aur.archlinux.org/calamares.git /tmp/calamares-aur/src
git -C /tmp/calamares-aur/src fetch --depth 1 origin \
  167151beb537c06cb75c8dbfd409799ba308bb66
git -C /tmp/calamares-aur/src checkout --detach \
  167151beb537c06cb75c8dbfd409799ba308bb66
git -C /tmp/calamares-aur/src rev-parse HEAD \
  >"$WORKSPACE/calamares-source-commit.txt"

chown -R lazzite-builder:lazzite-builder /tmp/calamares-aur
chown -R lazzite-builder:lazzite-builder \
  "$WORKSPACE/arch/profile/airootfs/etc/calamares"

if find "$WORKSPACE/dist" -mindepth 1 -maxdepth 1 ! -name '.gitkeep' -print -quit | grep -q .; then
  printf 'Error: dist contains unexpected files.\n' >&2
  exit 1
fi
