#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)"
PROFILE_DIR="$ROOT_DIR/arch/profile"

required_files=(
  "$ROOT_DIR/arch/build-iso-on-github-runner.sh"
  "$ROOT_DIR/arch/build-iso-in-mount-namespace.sh"
  "$ROOT_DIR/arch/build-iso-in-bootstrap.sh"
  "$ROOT_DIR/arch/verify-live-image.sh"
  "$ROOT_DIR/arch/build-iso.sh"
  "$ROOT_DIR/arch/archive-mirrorlist"
  "$ROOT_DIR/arch/INSTALLATION.md"
  "$PROFILE_DIR/profiledef.sh"
  "$PROFILE_DIR/pacman.conf"
  "$PROFILE_DIR/packages.x86_64"
  "$PROFILE_DIR/grub/grub.cfg"
  "$PROFILE_DIR/syslinux/syslinux.cfg"
  "$PROFILE_DIR/efiboot/loader/entries/01-lazzite.conf"
  "$PROFILE_DIR/airootfs/etc/os-release"
  "$PROFILE_DIR/airootfs/etc/sddm.conf.d/10-lazzite.conf"
  "$PROFILE_DIR/airootfs/etc/sysusers.d/lazzite-live.conf"
  "$PROFILE_DIR/airootfs/etc/systemd/system-generators/lazzite-live-services"
  "$PROFILE_DIR/airootfs/etc/systemd/system/sddm.service.d/10-lazzite-live-user.conf"
  "$PROFILE_DIR/airootfs/usr/lib/systemd/system/lazzite-live-user.service"
  "$PROFILE_DIR/airootfs/usr/local/libexec/lazzite-live-user"
  "$PROFILE_DIR/airootfs/etc/sudoers.d/10-lazzite-live"
  "$PROFILE_DIR/airootfs/etc/calamares/settings.conf"
  "$PROFILE_DIR/airootfs/etc/calamares/modules/displaymanager.conf"
  "$PROFILE_DIR/airootfs/etc/calamares/modules/users.conf"
  "$PROFILE_DIR/airootfs/etc/calamares/modules/unpackfs.conf"
  "$PROFILE_DIR/airootfs/etc/calamares/modules/partition.conf"
  "$PROFILE_DIR/airootfs/etc/calamares/modules/bootloader.conf"
  "$PROFILE_DIR/airootfs/etc/calamares/modules/packages.conf"
  "$PROFILE_DIR/airootfs/etc/pacman.conf"
  "$PROFILE_DIR/airootfs/usr/share/icons/hicolor/scalable/apps/lazzite.svg"
  "$PROFILE_DIR/airootfs/usr/share/icons/hicolor/scalable/apps/lazzite-installer.svg"
)

for file in "${required_files[@]}"; do
  if [ ! -f "$file" ]; then
    printf 'Error: missing required profile file: %s\n' "$file" >&2
    exit 1
  fi
done

bash -n "$ROOT_DIR/arch/build-iso.sh"
bash -n "$ROOT_DIR/arch/build-iso-on-github-runner.sh"
bash -n "$ROOT_DIR/arch/build-iso-in-mount-namespace.sh"
bash -n "$ROOT_DIR/arch/build-iso-in-bootstrap.sh"
bash -n "$ROOT_DIR/arch/verify-live-image.sh"
bash -n "$PROFILE_DIR/airootfs/usr/local/libexec/lazzite-live-user"
sh -n "$PROFILE_DIR/airootfs/etc/systemd/system-generators/lazzite-live-services"

for setting in \
  'DisplayServer=x11' \
  'SessionDir=/usr/share/xsessions' \
  'SessionDir=/usr/share/lazzite/disabled-wayland-sessions' \
  'RememberLastSession=false' \
  'User=liveuser' \
  'Session=plasmax11'
do
  if ! grep -Fxq "$setting" "$PROFILE_DIR/airootfs/etc/sddm.conf.d/10-lazzite.conf"; then
    printf 'Error: SDDM config is missing X11/live default: %s\n' "$setting" >&2
    exit 1
  fi
done

if ! grep -Fq 'executable: /usr/bin/startplasma-x11' \
  "$PROFILE_DIR/airootfs/etc/calamares/modules/displaymanager.conf" ||
  ! grep -Fq 'desktopFile: plasmax11' \
  "$PROFILE_DIR/airootfs/etc/calamares/modules/displaymanager.conf"; then
  printf 'Error: Calamares display-manager default must use the Plasma X11 executable.\n' >&2
  exit 1
fi

if ! grep -Fq 'sudo -n /usr/bin/calamares -d' \
  "$PROFILE_DIR/airootfs/usr/local/bin/calamares-install-lazzite"; then
  printf 'Error: Calamares launcher must use non-interactive, passwordless sudo.\n' >&2
  exit 1
fi

if ! grep -Fq 'doAutologin: false' "$PROFILE_DIR/airootfs/etc/calamares/modules/users.conf"; then
  printf 'Error: installed systems must not enable autologin by default.\n' >&2
  exit 1
fi
if ! grep -Fq 'setRootPassword: false' "$PROFILE_DIR/airootfs/etc/calamares/modules/users.conf"; then
  printf 'Error: Calamares must leave the installed root account disabled by default.\n' >&2
  exit 1
fi
cleanup_step="$(grep -n 'shellprocess@lazzite-cleanup' \
  "$PROFILE_DIR/airootfs/etc/calamares/settings.conf" | cut -d: -f1)"
users_step="$(grep -n '^[[:space:]]*-[[:space:]]*users$' \
  "$PROFILE_DIR/airootfs/etc/calamares/settings.conf" | tail -n1 | cut -d: -f1)"
if [ -z "$cleanup_step" ] || [ -z "$users_step" ] || [ "$cleanup_step" -ge "$users_step" ]; then
  printf 'Error: live-only cleanup must run before Calamares creates the installed user.\n' >&2
  exit 1
fi

if ! grep -Fq "useradd --uid 1000 --gid liveuser --groups wheel" \
  "$PROFILE_DIR/airootfs/usr/local/libexec/lazzite-live-user" ||
  ! grep -Fq -- "--password '!'" "$PROFILE_DIR/airootfs/usr/local/libexec/lazzite-live-user"; then
  printf 'Error: Live user creation must use UID 1000 and a locked, unset password.\n' >&2
  exit 1
fi
if ! grep -Fq 'passwd --lock root' "$PROFILE_DIR/airootfs/usr/local/libexec/lazzite-live-user"; then
  printf 'Error: the Live root account must be locked during boot.\n' >&2
  exit 1
fi

required_packages=(
  base linux linux-firmware mkinitcpio-archiso grub efibootmgr
  networkmanager bluez pipewire plasma-desktop plasma-x11-session sddm xorg-server xorg-xinit
  dolphin konsole firefox vlc calamares kpmcore plymouth sudo python-pyqt6
  shadow arch-install-scripts
)

for package in "${required_packages[@]}"; do
  if ! grep -Fxq "$package" "$PROFILE_DIR/packages.x86_64"; then
    printf 'Error: required package is missing from packages.x86_64: %s\n' "$package" >&2
    exit 1
  fi
done

if grep -Eq '^[[:space:]]*(mkfs|wipefs|fdisk|sfdisk|sgdisk|parted)[[:space:]]' \
  "$ROOT_DIR/arch/build-iso.sh" "$PROFILE_DIR"/*.sh 2>/dev/null; then
  printf 'Error: the build profile contains a host disk operation.\n' >&2
  exit 1
fi

if ! grep -Fq 'bootmodes=(' "$PROFILE_DIR/profiledef.sh"; then
  printf 'Error: profiledef.sh does not define bootmodes.\n' >&2
  exit 1
fi

for bootmode in 'bios.syslinux' 'uefi.grub'; do
  if ! grep -Fq "$bootmode" "$PROFILE_DIR/profiledef.sh"; then
    printf 'Error: missing boot mode: %s\n' "$bootmode" >&2
    exit 1
  fi
done

if grep -Eq 'bios\.syslinux\.(mbr|eltorito)|uefi-(x64|ia32)\.grub' "$PROFILE_DIR/profiledef.sh"; then
  printf 'Error: profile uses deprecated archiso bootmode identifiers.\n' >&2
  exit 1
fi

if grep -Eq '^[[:space:]]*lazzite-[a-z-]+[[:space:]]*$' "$PROFILE_DIR/packages.x86_64"; then
  printf 'Error: profile references a LAZZITE package that is not available in a configured repository.\n' >&2
  exit 1
fi

if ! grep -Fq 'SigLevel = Required DatabaseRequired' "$PROFILE_DIR/pacman.conf"; then
  printf 'Error: LAZZITE build repository must require package and database signatures.\n' >&2
  exit 1
fi
for setting in \
  'ParallelDownloads = 1' \
  'XferCommand = /usr/bin/curl --retry 5 --retry-connrefused --retry-delay 2 --speed-limit 1 --speed-time 60 --connect-timeout 30 --location --fail --output %o %u'
do
  if ! grep -Fxq "$setting" "$PROFILE_DIR/pacman.conf"; then
    printf 'Error: pacman download resilience setting is missing: %s\n' "$setting" >&2
    exit 1
  fi
done
for mirror in \
  'Server = https://umea.archive.pkgbuild.com/repos/2026/10/02/$repo/os/$arch' \
  'Server = https://archive.archlinux.org/repos/2026/10/02/$repo/os/$arch'
do
  if ! grep -Fxq "$mirror" "$ROOT_DIR/arch/archive-mirrorlist"; then
    printf 'Error: official Arch snapshot mirror is missing: %s\n' "$mirror" >&2
    exit 1
  fi
done
if ! grep -Fq 'install -m 0644 "$WORKSPACE/arch/archive-mirrorlist" /etc/pacman.d/mirrorlist' \
  "$ROOT_DIR/arch/build-iso-in-bootstrap.sh" ||
  ! grep -Fq 'for attempt in 1 2 3; do' "$ROOT_DIR/arch/build-iso-in-bootstrap.sh" ||
  ! grep -Fq 'pacman -Syyuu --needed --noconfirm' "$ROOT_DIR/arch/build-iso-in-bootstrap.sh" ||
  ! grep -Fq 'bootstrap package installation failed after three attempts' \
    "$ROOT_DIR/arch/build-iso-in-bootstrap.sh" ||
  ! grep -Fq "grep -Eq '^[[:space:]]*XferCommand[[:space:]]*=' /etc/pacman.conf" \
    "$ROOT_DIR/arch/build-iso-in-bootstrap.sh" ||
  ! grep -Fq 'XferCommand = $download_command' "$ROOT_DIR/arch/build-iso-in-bootstrap.sh" ||
  ! grep -Fq 'curl' "$ROOT_DIR/arch/build-iso-in-bootstrap.sh"; then
  printf 'Error: bootstrap must use pinned mirrors, force-sync databases and retry boundedly.\n' >&2
  exit 1
fi

printf 'LAZZITE Arch profile validation passed.\n'
