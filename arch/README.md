# LAZZITE OS Arch Edition Beta 0.1

This directory contains a separate Archiso profile. It does not modify or
replace the existing Debian/live-build configuration.

## Build

For a local build, use an Arch Linux x86_64 host:

```sh
bash arch/build-iso.sh
```

GitHub Actions uses an official Arch bootstrap archive with a verified
signature, running inside a private mount namespace on the hosted Ubuntu VM.
This avoids nested container mount restrictions without expanding container
privileges. The workflow build does not use host disks or install anything on
the runner.

Required tools:

- `archiso`
- `mkarchiso`
- `pacman`
- `makepkg`
- `repo-add`
- `xorriso`
- `mksquashfs`

The regular live account is created at boot by a dedicated systemd service; a
systemd generator activates it before SDDM and starts the other live services.
The Live ISO autologs into Plasma X11.
Calamares is explicitly configured to select the X11 session for installed
systems, and its cleanup module removes the live-only autologin configuration.

The build creates:

```text
dist/LAZZITE-ARCH-BETA-0.1-x86_64.iso
dist/LAZZITE-ARCH-BETA-0.1-x86_64.iso.sha256
```

See [INSTALLATION.md](INSTALLATION.md) for Live credentials, installation,
X11 verification, and authorization troubleshooting.

## Safety

The build script only creates files in `arch/work`, `/tmp/lazzite-repo`, and
`dist`. It does not format disks, modify EFI variables, install a bootloader,
or run the Calamares installer.

Installation testing must be performed in a disposable virtual machine or on
a dedicated test disk. Windows 11, GPT/MBR, EFI, BCD, and the Windows Boot
Manager must remain untouched.

## Known limitations

- Calamares is sourced from AUR and requires a reproducible package/build policy.
- The Calamares sequence and first-boot session are beta configurations and
  still require a disposable-VM installation test.
- Dual boot, Secure Boot, encrypted installation, and post-install boot are unverified.
- Plymouth package availability and initramfs integration require build-time validation.
- NVIDIA proprietary driver support is not included in the default Beta profile.
- The build uses the 2026-10-02 Arch Linux Archive snapshot. Updates to newer
  Plasma releases may remove the separate X11 session package; do not assume
  X11 remains available after changing the pinned package set.
- The snapshot is served from the official Umeå archive mirror with the
  official archive host as fallback. Pacman downloads are serialized; the
  bootstrap transaction retries three times, while later package downloads
  use curl retries and a bounded low-speed timeout. Signature verification
  remains enabled throughout.
