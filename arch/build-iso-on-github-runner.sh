#!/usr/bin/env bash
set -euo pipefail

: "${RUNNER_TEMP:?GitHub Actions must provide RUNNER_TEMP}"
: "${GITHUB_WORKSPACE:?GitHub Actions must provide GITHUB_WORKSPACE}"

bootstrap_version="2026.10.01"
bootstrap_key="3E80CA1A8B89F69CBA57D98A76A5EF9054449A5C"
bootstrap_url="https://geo.mirror.pkgbuild.com/iso/${bootstrap_version}"
bootstrap_dir="$RUNNER_TEMP/lazzite-arch-bootstrap-${bootstrap_version}"
bootstrap_cache_dir="$RUNNER_TEMP/lazzite-arch-bootstrap-cache"
bootstrap_archive="$bootstrap_cache_dir/archlinux-bootstrap-${bootstrap_version}-x86_64.tar.zst"
bootstrap_signature="$bootstrap_dir/archlinux-bootstrap-${bootstrap_version}-x86_64.tar.zst.sig"
package_cache_dir="$RUNNER_TEMP/lazzite-arch-pacman-cache"
rootfs="$bootstrap_dir/root.x86_64"
gnupg_dir="$bootstrap_dir/gnupg"

for tool in curl gpg sudo unshare; do
  if ! command -v "$tool" >/dev/null 2>&1; then
    printf 'Error: required runner tool is missing: %s\n' "$tool" >&2
    exit 1
  fi
done

mkdir -p "$bootstrap_dir" "$bootstrap_cache_dir" "$package_cache_dir"

download_file() {
  local url="$1"
  local output="$2"
  local partial="${output}.part"

  rm -f "$partial"
  if ! curl --fail --location --retry 4 --retry-connrefused \
    --retry-max-time 900 --connect-timeout 30 --max-time 600 \
    --speed-limit 1024 --speed-time 45 --show-error \
    "$url" --output "$partial"; then
    rm -f "$partial"
    printf 'Error: download failed: %s\n' "$url" >&2
    return 1
  fi
  if [ ! -s "$partial" ]; then
    printf 'Error: download returned an empty file: %s\n' "$url" >&2
    rm -f "$partial"
    return 1
  fi
  mv "$partial" "$output"
}

if [ ! -s "$bootstrap_archive" ]; then
  download_file \
    "$bootstrap_url/archlinux-bootstrap-${bootstrap_version}-x86_64.tar.zst" \
    "$bootstrap_archive"
fi
download_file \
  "$bootstrap_url/archlinux-bootstrap-${bootstrap_version}-x86_64.tar.zst.sig" \
  "$bootstrap_signature"

mkdir -m 0700 "$gnupg_dir"
timeout 60s gpg --homedir "$gnupg_dir" --batch --keyserver hkps://keyserver.ubuntu.com \
  --keyserver-options timeout=30 \
  --recv-keys "$bootstrap_key"
actual_key="$(gpg --homedir "$gnupg_dir" --with-colons --fingerprint "$bootstrap_key" \
  | awk -F: '$1 == "fpr" { print $10; exit }')"
if [ "$actual_key" != "$bootstrap_key" ]; then
  printf 'Error: Arch bootstrap signing key fingerprint mismatch.\n' >&2
  exit 1
fi
gpg --homedir "$gnupg_dir" --batch \
  --verify "$bootstrap_signature" "$bootstrap_archive"
zstd -t "$bootstrap_archive"

sudo tar --zstd -xf "$bootstrap_archive" -C "$bootstrap_dir"
if [ ! -x "$rootfs/bin/bash" ]; then
  printf 'Error: Arch bootstrap archive did not contain the expected rootfs.\n' >&2
  exit 1
fi

sudo unshare --mount --propagation private --fork /bin/bash \
  "$GITHUB_WORKSPACE/arch/build-iso-in-mount-namespace.sh" \
  "$rootfs" "$GITHUB_WORKSPACE" "$package_cache_dir"
