#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)"
PROFILE_DIR="$ROOT_DIR/arch/profile"
WORK_DIR="${LAZZITE_WORK_DIR:-$ROOT_DIR/arch/work}"
OUT_DIR="$ROOT_DIR/dist"
REPO_DIR="/tmp/lazzite-repo"
bash "$ROOT_DIR/arch/validate-profile.sh"

OUTPUT_ISO="$OUT_DIR/LAZZITE-ARCH-BETA-0.1-x86_64.iso"
if [ -e "$OUTPUT_ISO" ] || [ -e "$OUTPUT_ISO.sha256" ]; then
  printf 'Error: refusing to overwrite an existing Arch ISO or checksum in %s\n' "$OUT_DIR" >&2
  exit 1
fi

for tool in mkarchiso pacman makepkg repo-add sha256sum gpg; do
  if ! command -v "$tool" >/dev/null 2>&1; then
    printf 'Error: required Arch Linux tool is missing: %s\n' "$tool" >&2
    exit 1
  fi
done

if [ "$(uname -m)" != "x86_64" ]; then
  printf 'Error: LAZZITE Arch Edition supports x86_64 only.\n' >&2
  exit 1
fi

mkdir -p "$REPO_DIR" "$OUT_DIR"
if [ -L "$WORK_DIR" ]; then
  printf 'Error: refusing to use a symlink as the build work directory: %s\n' "$WORK_DIR" >&2
  exit 1
fi
if [ -d "$WORK_DIR" ] && [ -n "$(find "$WORK_DIR" -mindepth 1 -maxdepth 1 -print -quit)" ]; then
  printf 'Error: build work directory is not empty; refusing to remove its contents: %s\n' "$WORK_DIR" >&2
  exit 1
fi
mkdir -p "$WORK_DIR"

run_makepkg() {
  local package_dir="$1"
  (
    cd "$package_dir"
    if [ "$(id -u)" -eq 0 ] && command -v runuser >/dev/null 2>&1; then
      if ! id lazzite-builder >/dev/null 2>&1; then
        printf 'Error: makepkg cannot run as root; create the lazzite-builder user first.\n' >&2
        exit 1
      fi
      runuser -u lazzite-builder -- makepkg --syncdeps --noconfirm --clean --cleanbuild --force
    else
        makepkg --syncdeps --noconfirm --clean --cleanbuild --force
    fi
  )
}

build_local_package() {
  local package_dir="$1"
  local package_name="$2"
  local package_file
  run_makepkg "$package_dir"
  package_file="$(find "$package_dir" -maxdepth 1 -type f -name "$package_name-[0-9]*-x86_64.pkg.tar.zst" -printf '%f\n' | sort | tail -n 1)"
  if [ -z "$package_file" ]; then
    printf 'Error: makepkg did not create the %s package in %s\n' "$package_name" "$package_dir" >&2
    exit 1
  fi
  gpg --batch --yes --local-user "$LAZZITE_REPO_KEY" \
    --detach-sign --output "$package_dir/$package_file.sig" "$package_dir/$package_file"
  cp -f "$package_dir/$package_file" "$package_dir/$package_file.sig" "$REPO_DIR/"
}

if [ -z "${LAZZITE_REPO_KEY:-}" ] || ! gpg --list-secret-keys "$LAZZITE_REPO_KEY" >/dev/null 2>&1; then
  printf 'Error: set LAZZITE_REPO_KEY to an available local signing key.\n' >&2
  exit 1
fi

if [ -z "${LAZZITE_CALAMARES_AUR_DIR:-}" ] || [ ! -f "$LAZZITE_CALAMARES_AUR_DIR/PKGBUILD" ]; then
  printf 'Error: provide the Calamares PKGBUILD directory using LAZZITE_CALAMARES_AUR_DIR.\n' >&2
  exit 1
fi

build_local_package "$LAZZITE_CALAMARES_AUR_DIR" calamares
repo-add --sign --key "$LAZZITE_REPO_KEY" "$REPO_DIR/lazzite.db.tar.zst" "$REPO_DIR"/*.pkg.tar.zst

printf 'Building LAZZITE Arch ISO...\n'
if [ -n "${LAZZITE_BUILD_USER:-}" ]; then
  if [ "$(id -u)" -ne 0 ] || ! id "$LAZZITE_BUILD_USER" >/dev/null 2>&1; then
    printf 'Error: LAZZITE_BUILD_USER requires root invocation and an existing unprivileged build user.\n' >&2
    exit 1
  fi
  if [ -L "$OUT_DIR" ] || [ -L "$OUT_DIR/.gitkeep" ] || [ -n "$(find "$OUT_DIR" -mindepth 1 -maxdepth 1 ! -name '.gitkeep' -print -quit)" ]; then
    printf 'Error: refusing to change ownership of a symlink or output directory containing unexpected files: %s\n' "$OUT_DIR" >&2
    exit 1
  fi
  if [ ! -d /tmp/lazzite-pacman-gnupg ]; then
    printf 'Error: the build-user pacman keyring is missing.\n' >&2
    exit 1
  fi
  build_pacman_conf="$(mktemp /tmp/lazzite-build-pacman.XXXXXX)"
  sed '/^\[options\]/a GPGDir = /tmp/lazzite-pacman-gnupg' "$PROFILE_DIR/pacman.conf" > "$build_pacman_conf"
  chmod 0644 "$build_pacman_conf"
  chown "$LAZZITE_BUILD_USER:$LAZZITE_BUILD_USER" "$WORK_DIR" "$OUT_DIR"
  runuser -u "$LAZZITE_BUILD_USER" -- mkarchiso -C "$build_pacman_conf" -v -w "$WORK_DIR" -o "$OUT_DIR" "$PROFILE_DIR"
  rm -f "$build_pacman_conf"
else
  mkarchiso -v -w "$WORK_DIR" -o "$OUT_DIR" "$PROFILE_DIR"
fi

bash "$ROOT_DIR/arch/verify-live-image.sh" "$WORK_DIR/x86_64/airootfs"

if [ ! -s "$OUTPUT_ISO" ]; then
  printf 'Error: mkarchiso did not create an ISO.\n' >&2
  exit 1
fi

(cd "$OUT_DIR" && sha256sum "$(basename "$OUTPUT_ISO")" > "$(basename "$OUTPUT_ISO").sha256")

printf 'Created %s\n' "$OUTPUT_ISO"
printf 'SHA-256: %s\n' "$(awk '{ print $1 }' "$OUTPUT_ISO.sha256")"
