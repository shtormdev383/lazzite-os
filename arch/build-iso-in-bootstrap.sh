#!/usr/bin/env bash
set -euo pipefail

if [ "$EUID" -ne 0 ]; then
  printf 'Error: Arch bootstrap preparation must run as root.\n' >&2
  exit 1
fi

WORKSPACE=/workspace
install -m 0644 "$WORKSPACE/arch/archive-mirrorlist" /etc/pacman.d/mirrorlist
if grep -Eq '^[[:space:]]*ParallelDownloads[[:space:]]*=' /etc/pacman.conf; then
  sed -i 's/^[[:space:]]*ParallelDownloads[[:space:]]*=.*/ParallelDownloads = 5/' \
    /etc/pacman.conf
else
  sed -i '/^\[options\]/a ParallelDownloads = 5' /etc/pacman.conf
fi
pacman-key --init
pacman-key --populate archlinux

# Refresh the bootstrap trust database before installing the full build toolchain.
# Keeping this as a separate transaction avoids validating newer package signatures
# with the older keyring shipped inside the bootstrap archive.
retry_delay=2
for attempt in 1 2 3; do
  if timeout 5m pacman -Sy --needed --noconfirm archlinux-keyring; then
    break
  fi
  if [ "$attempt" -eq 3 ]; then
    printf 'Error: failed to update archlinux-keyring after three attempts.\n' >&2
    exit 1
  fi
  printf 'Warning: archlinux-keyring update failed (attempt %s/3); retrying in %ss.\n' \
    "$attempt" "$retry_delay" >&2
  sleep "$retry_delay"
  retry_delay=$((retry_delay * 2))
done
pacman-key --populate archlinux

retry_delay=2
for attempt in 1 2 3; do
  if timeout 10m pacman -Syyuu --needed --noconfirm \
    archiso grub syslinux git base-devel sudo file dosfstools mtools curl \
    xorriso squashfs-tools; then
    break
  fi
  if [ "$attempt" -eq 3 ]; then
    printf 'Error: bootstrap package installation failed after three attempts.\n' >&2
    exit 1
  fi
  printf 'Warning: bootstrap package transaction failed (attempt %s/3); retrying in %ss.\n' \
    "$attempt" "$retry_delay" >&2
  sleep "$retry_delay"
  retry_delay=$((retry_delay * 2))
done

download_command='/usr/bin/curl --retry 4 --retry-connrefused --retry-max-time 900 --connect-timeout 30 --max-time 300 --speed-limit 1024 --speed-time 45 --location --fail --show-error --output %o %u'
if ! grep -Eq '^[[:space:]]*XferCommand[[:space:]]*=' /etc/pacman.conf; then
  sed -i "/^\[options\]/a XferCommand = $download_command" /etc/pacman.conf
fi
command -v curl >/dev/null || {
  printf 'Error: curl was not installed for reliable package downloads.\n' >&2
  exit 1
}

# Import the official SonicDE Arch repository key and pin its full fingerprint.
sonicde_key=/tmp/sonicde-archlinux.asc
sonicde_fingerprint=A85BB166B49A4C58C39125073B87898C73F11DF5
curl --retry 4 --retry-connrefused --retry-max-time 900 --connect-timeout 30 \
  --max-time 300 --speed-limit 1024 --speed-time 45 --location --fail --show-error \
  --output "$sonicde_key" https://sonicde-arch.github.io/sonicde-archlinux.asc
actual_sonicde_fingerprint="$(gpg --show-keys --with-colons "$sonicde_key" | \
  awk -F: '$1 == "fpr" { print $10; exit }')"
if [ "$actual_sonicde_fingerprint" != "$sonicde_fingerprint" ]; then
  printf 'Error: SonicDE repository signing-key fingerprint mismatch.\n' >&2
  exit 1
fi
pacman-key --add "$sonicde_key"
pacman-key --lsign-key "$sonicde_fingerprint"
if ! grep -Fq '[sonicde]' /etc/pacman.conf; then
  cat >>/etc/pacman.conf <<'SONICDE_REPOSITORY'
[sonicde]
SigLevel = Required DatabaseRequired
Server = https://sonicde-arch.github.io/$arch
SONICDE_REPOSITORY
fi
pacman -Sy --needed --noconfirm

grep -F -q 'NAME="Arch Linux"' /etc/os-release
[ "$(uname -m)" = x86_64 ]
bash "$WORKSPACE/arch/validate-profile.sh"
for tool in mkarchiso pacman makepkg repo-add sha256sum xorriso mksquashfs curl; do
  command -v "$tool" >/dev/null || {
    printf 'Error: required Arch build tool is missing: %s\n' "$tool" >&2
    exit 1
  }
done
pacman -Si sonicde-meta xorg-server xorg-xinit >/dev/null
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
pacman-key --export "$sonicde_fingerprint" \
  >"$WORKSPACE/arch/profile/airootfs/usr/share/pacman/keyrings/sonicde.gpg"
printf '%s:4:\n' "$sonicde_fingerprint" \
  >"$WORKSPACE/arch/profile/airootfs/usr/share/pacman/keyrings/sonicde-trusted"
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

calamares_dir=/tmp/calamares-aur/src
calamares_commit=167151beb537c06cb75c8dbfd409799ba308bb66
mkdir -p "$calamares_dir"
git -C "$calamares_dir" init
git -C "$calamares_dir" remote add origin https://aur.archlinux.org/calamares.git
retry_delay=2
for attempt in 1 2 3; do
  if timeout 5m git -C "$calamares_dir" \
    -c http.connectTimeout=30 \
    -c http.lowSpeedLimit=1024 \
    -c http.lowSpeedTime=45 \
    fetch --depth 1 origin "$calamares_commit"; then
    break
  fi
  if [ "$attempt" -eq 3 ]; then
    printf 'Error: could not fetch pinned Calamares source commit after three attempts.\n' >&2
    exit 1
  fi
  printf 'Warning: Calamares source fetch failed (attempt %s/3); retrying in %ss.\n' \
    "$attempt" "$retry_delay" >&2
  sleep "$retry_delay"
  retry_delay=$((retry_delay * 2))
done
git -C "$calamares_dir" checkout --detach FETCH_HEAD
git -C "$calamares_dir" rev-parse HEAD \
  >"$WORKSPACE/calamares-source-commit.txt"

chown -R lazzite-builder:lazzite-builder /tmp/calamares-aur
chown -R lazzite-builder:lazzite-builder \
  "$WORKSPACE/arch/profile/airootfs/etc/calamares"

if find "$WORKSPACE/dist" -mindepth 1 -maxdepth 1 ! -name '.gitkeep' -print -quit | grep -q .; then
  printf 'Error: dist contains unexpected files.\n' >&2
  exit 1
fi
