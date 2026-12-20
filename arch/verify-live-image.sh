#!/usr/bin/env bash
set -euo pipefail

if [ "$#" -ne 1 ] || [ ! -d "$1" ]; then
  printf 'Usage: %s <archiso-airootfs-directory>\n' "$0" >&2
  exit 2
fi

airootfs="$1"
required_paths=(
  usr/bin/Xorg
  usr/bin/startplasma-x11
  usr/share/xsessions/sonicde.desktop
  usr/bin/calamares
  usr/bin/ldd
  usr/bin/pacman
  usr/lib/qt6/plugins/platforms/libqxcb.so
  home/liveuser
  usr/share/pacman/keyrings/sonicde.gpg
  usr/share/pacman/keyrings/sonicde-trusted
  etc/sddm.conf.d/10-lazzite.conf
  etc/calamares/modules/displaymanager.conf
  etc/calamares/modules/users.conf
  etc/systemd/system/sddm.service.d/10-lazzite-live-user.conf
  etc/systemd/system-generators/lazzite-live-services
  usr/lib/systemd/system/lazzite-live-user.service
  usr/local/libexec/lazzite-live-user
  usr/local/bin/calamares-install-lazzite
)

for path in "${required_paths[@]}"; do
  if [ ! -e "$airootfs/$path" ]; then
    printf 'Error: expected live image file is missing: %s\n' "$path" >&2
    exit 1
  fi
done

for path in \
  usr/local/libexec/lazzite-live-user \
  usr/local/bin/calamares-install-lazzite \
  etc/systemd/system-generators/lazzite-live-services
do
  if [ ! -x "$airootfs/$path" ]; then
    printf 'Error: expected live image command is not executable: %s\n' "$path" >&2
    exit 1
  fi
done

home_owner="$(stat -c '%u:%g' "$airootfs/home/liveuser")"
if [ "$home_owner" != 1000:1000 ]; then
  printf 'Error: Live home must be owned by UID:GID 1000:1000 (got %s).\n' "$home_owner" >&2
  exit 1
fi

if ! grep -Fq 'ExecStart=/usr/local/libexec/lazzite-live-user' \
  "$airootfs/usr/lib/systemd/system/lazzite-live-user.service"; then
  printf 'Error: live-user service does not invoke its provisioning script.\n' >&2
  exit 1
fi
if ! grep -Fq 'Requires=lazzite-live-user.service' \
  "$airootfs/etc/systemd/system/sddm.service.d/10-lazzite-live-user.conf" ||
  ! grep -Fq 'After=lazzite-live-user.service' \
  "$airootfs/etc/systemd/system/sddm.service.d/10-lazzite-live-user.conf"; then
  printf 'Error: SDDM must wait for successful live-user provisioning.\n' >&2
  exit 1
fi
if ! grep -Fq "useradd --uid 1000 --gid liveuser --groups wheel" \
  "$airootfs/usr/local/libexec/lazzite-live-user"; then
  printf 'Error: live-user is not provisioned as a regular wheel user.\n' >&2
  exit 1
fi
if ! grep -Fq 'passwd --lock root' "$airootfs/usr/local/libexec/lazzite-live-user"; then
  printf 'Error: Live root account must be locked before SDDM starts.\n' >&2
  exit 1
fi
if ! grep -Fq -- "--password '!'" "$airootfs/usr/local/libexec/lazzite-live-user"; then
  printf 'Error: live-user password must remain locked and unset.\n' >&2
  exit 1
fi

session_file="$airootfs/usr/share/xsessions/sonicde.desktop"
if ! grep -Eq '^(Exec|TryExec)=.*startplasma-x11([[:space:]]|$)' "$session_file"; then
  printf 'Error: SonicDE X11 session file does not launch startplasma-x11.\n' >&2
  exit 1
fi

sddm_config="$airootfs/etc/sddm.conf.d/10-lazzite.conf"
for setting in \
  'DisplayServer=x11' \
  'SessionDir=/usr/share/xsessions' \
  'SessionDir=/usr/share/lazzite/disabled-wayland-sessions' \
  'RememberLastSession=false' \
  'Session=sonicde'
do
  if ! grep -Fxq "$setting" "$sddm_config"; then
    printf 'Error: SDDM X11 default is missing: %s\n' "$setting" >&2
    exit 1
  fi
done

sudoers_file="$airootfs/etc/sudoers.d/10-lazzite-live"
if ! grep -Fq 'liveuser ALL=(ALL) NOPASSWD: /usr/bin/calamares' "$sudoers_file"; then
  printf 'Error: Live Calamares authorization is missing.\n' >&2
  exit 1
fi
if grep -Fq 'NOPASSWD: ALL' "$sudoers_file"; then
  printf 'Error: Live sudoers must not grant blanket passwordless root access.\n' >&2
  exit 1
fi
if ! visudo -c -f "$sudoers_file"; then
  printf 'Error: Live sudoers configuration is invalid.\n' >&2
  exit 1
fi

package_record="$(chroot "$airootfs" /usr/bin/pacman -Q calamares 2>&1)" || {
  printf 'Error: Calamares is not registered as an installed package.\n' >&2
  printf '%s\n' "$package_record" >&2
  exit 1
}
printf 'Verified installed package: %s\n' "$package_record"

package_files="$(chroot "$airootfs" /usr/bin/pacman -Qk calamares 2>&1)" || {
  printf 'Error: pacman could not validate the installed Calamares package files.\n' >&2
  printf '%s\n' "$package_files" >&2
  exit 1
}
if grep -Eq '[1-9][0-9]* missing files?' <<<"$package_files"; then
  printf 'Error: Calamares package files are missing from the live root.\n' >&2
  printf '%s\n' "$package_files" >&2
  exit 1
fi

for runtime_file in /usr/bin/calamares /usr/lib/qt6/plugins/platforms/libqxcb.so; do
  if ! dependencies="$(chroot "$airootfs" /usr/bin/ldd "$runtime_file" 2>&1)"; then
    printf 'Error: unable to inspect dynamic dependencies for %s.\n' "$runtime_file" >&2
    printf '%s\n' "$dependencies" >&2
    exit 1
  fi
  if grep -Fq 'not found' <<<"$dependencies"; then
    printf 'Error: unresolved dynamic dependencies for %s.\n' "$runtime_file" >&2
    printf '%s\n' "$dependencies" >&2
    exit 1
  fi
done

sonicde_record="$(chroot "$airootfs" /usr/bin/pacman -Q sonicde-meta 2>&1)" || {
  printf 'Error: SonicDE meta package is not registered as installed.\n' >&2
  printf '%s\n' "$sonicde_record" >&2
  exit 1
}
printf 'Verified desktop package: %s\n' "$sonicde_record"

printf 'Verified live SonicDE X11 session, SDDM defaults, SonicDE keyring, Calamares package files, Qt XCB plugin, and linked libraries.\n'
