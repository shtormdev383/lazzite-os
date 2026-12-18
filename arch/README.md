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

The live account is created at boot through `systemd-sysusers`; a systemd
generator activates the live services. This avoids a build-time chroot hook
and lets the CI build run with the runner's default container security profile.
The Calamares cleanup module removes these live-only settings from the installed
system.

The build creates:

```text
dist/LAZZITE-ARCH-BETA-0.1-x86_64.iso
dist/LAZZITE-ARCH-BETA-0.1-x86_64.iso.sha256
```

## Safety

The build script only creates files in `arch/work`, `/tmp/lazzite-repo`, and
`dist`. It does not format disks, modify EFI variables, install a bootloader,
or run the Calamares installer.

Installation testing must be performed in a disposable virtual machine or on
a dedicated test disk. Windows 11, GPT/MBR, EFI, BCD, and the Windows Boot
Manager must remain untouched.

## Known limitations

- Calamares is sourced from AUR and requires a reproducible package/build policy.
- The Calamares sequence is beta configuration and is not yet hardware-tested.
- Dual boot, Secure Boot, encrypted installation, and post-install boot are unverified.
- Plymouth package availability and initramfs integration require build-time validation.
- NVIDIA proprietary driver support is not included in the default Beta profile.
- The build uses the 2026-10-02 Arch Linux Archive snapshot because Arch's
  newer Plasma 6.8 packages no longer provide the separate X11 session package.
  The resulting installation must be fully upgraded with `pacman -Syu` before
  normal use; current Plasma may then transition to Wayland-only.
