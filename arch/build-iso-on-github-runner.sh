#!/usr/bin/env bash
set -euo pipefail

: "${RUNNER_TEMP:?GitHub Actions must provide RUNNER_TEMP}"
: "${GITHUB_WORKSPACE:?GitHub Actions must provide GITHUB_WORKSPACE}"

bootstrap_version="2026.12.01"
bootstrap_key="3E80CA1A8B89F69CBA57D98A76A5EF9054449A5C"
bootstrap_url="https://geo.mirror.pkgbuild.com/iso/${bootstrap_version}"
bootstrap_dir="$RUNNER_TEMP/lazzite-arch-bootstrap-${bootstrap_version}"
bootstrap_archive="$bootstrap_dir/archlinux-bootstrap-${bootstrap_version}-x86_64.tar.zst"
rootfs="$bootstrap_dir/root.x86_64"
gnupg_dir="$bootstrap_dir/gnupg"

for tool in curl gpg sudo unshare; do
  if ! command -v "$tool" >/dev/null 2>&1; then
    printf 'Error: required runner tool is missing: %s\n' "$tool" >&2
    exit 1
  fi
done

mkdir -p "$bootstrap_dir"
curl --fail --location --retry 3 --silent --show-error \
  "$bootstrap_url/archlinux-bootstrap-${bootstrap_version}-x86_64.tar.zst" \
  --output "$bootstrap_archive"
curl --fail --location --retry 3 --silent --show-error \
  "$bootstrap_url/archlinux-bootstrap-${bootstrap_version}-x86_64.tar.zst.sig" \
  --output "$bootstrap_archive.sig"

mkdir -m 0700 "$gnupg_dir"
gpg --homedir "$gnupg_dir" --batch --keyserver hkps://keyserver.ubuntu.com \
  --recv-keys "$bootstrap_key"
actual_key="$(gpg --homedir "$gnupg_dir" --with-colons --fingerprint "$bootstrap_key" \
  | awk -F: '$1 == "fpr" { print $10; exit }')"
if [ "$actual_key" != "$bootstrap_key" ]; then
  printf 'Error: Arch bootstrap signing key fingerprint mismatch.\n' >&2
  exit 1
fi
gpg --homedir "$gnupg_dir" --batch --verify "$bootstrap_archive.sig" "$bootstrap_archive"

sudo tar --zstd -xf "$bootstrap_archive" -C "$bootstrap_dir"
if [ ! -x "$rootfs/bin/bash" ]; then
  printf 'Error: Arch bootstrap archive did not contain the expected rootfs.\n' >&2
  exit 1
fi

sudo unshare --mount --propagation private --fork /bin/bash \
  "$GITHUB_WORKSPACE/arch/build-iso-in-mount-namespace.sh" "$rootfs" "$GITHUB_WORKSPACE"
